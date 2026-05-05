# README - Implementación CKAN con Docker y Kubernetes

## Descripción

Este proyecto implementa una plataforma CKAN con soporte para:

* CKAN 2.11.4
* PostgreSQL 15
* Redis 7
* Solr 9
* DataPusher
* Harvest
* Kubernetes (Kind)
* Docker Compose

Sistema probado sobre:

* Ubuntu 24.04

Repositorio:

GitHub
`https://github.com/jumargo73/k8s_ckan`

---

# 1. Clonar el Proyecto

Ubicarse en `/srv`

```bash
cd /srv
git clone https://github.com/jumargo73/k8s_ckan.git
```

Ingresar al directorio:

```bash
cd /srv/k8s_ckan/docker/
```

---

# 2. Construcción de Imágenes Docker

## PostgreSQL

```bash
docker build -t CKAN/postgres:15 \
-f docker_postgres/postgres-image/Dockerfile \
docker_postgres/postgres-image
```

## Redis

```bash
docker build -t CKAN/redis:7 \
-f docker_redis/redis-image/Dockerfile \
docker_redis/redis-image
```

## Solr

```bash
docker build -t CKAN/ckan-solr:2.10-solr9 \
-f docker_solr/solr_image/Dockerfile \
docker_solr/solr_image
```

## DataPusher

```bash
docker build -t ckan/ckan-base-datapusher:0.0.21 \
-f docker_datapusher/datapusher_images/Dockerfile \
docker_datapusher/datapusher_images
```

## CKAN

```bash
docker build -t CKAN/ckan:2.11.4 \
-f docker_ckan/ckan_image/Dockerfile \
docker_ckan/ckan_image
```

## Harvest

```bash
docker build -t CKAN/harvest:2.11.4 \
-f docker_harvest/harvest_image/Dockerfile \
docker_harvest/harvest_image
```

---

# 3. Despliegue con Docker Compose

## Levantar PostgreSQL

```bash
cd /srv/k8s_ckan/docker/docker_postgres
docker compose -f docker_harvest/docker-compose.yml up -d
```

## Levantar CKAN y Harvest

```bash
cd /srv/k8s_ckan/docker

docker compose -f docker_ckan/docker-compose.yml up -d
docker compose -f docker_harvest/docker-compose.yml up -d
```

## Verificar Contenedores

```bash
docker ps -a
```

Todos los contenedores deben aparecer como:

```text
Up (healthy)
```

---

# 4. Configuración de Solr

## Crear Core CKAN

```bash
docker exec -u solr -it docker_ckan-solr-1 \
solr create_core -c ckan
```

## Crear Core Harvest

```bash
docker exec -u root -it docker_ckan-solr-1 \
mkdir -p /var/solr/data/ckan_harvest

docker exec -u root -it docker_ckan-solr-1 \
cp -r /var/solr/data/ckan/conf /var/solr/data/ckan_harvest/

docker exec -u root -it docker_ckan-solr-1 \
bash -c "echo 'name=ckan_harvest' > /var/solr/data/ckan_harvest/core.properties"

docker exec -u root -it docker_ckan-solr-1 \
chown -R solr:solr /var/solr/data/ckan_harvest

docker restart docker_ckan-solr-1
```

## Validar Core

```bash
docker exec -it docker_ckan-solr-1 \
curl "http://localhost:8983/solr/admin/cores?action=STATUS&core=ckan_harvest"
```

---

# 5. Validación de Bases de Datos

Ingresar a PostgreSQL:

```bash
docker exec -it docker_postgres-ckan-1 psql -U postgres
```

## Listar Bases de Datos

```sql
\l
```

Debe existir:

* ckan_default
* datastore_default

---

# 6. Crear Bases de Datos Manualmente

Si las bases no existen:

```bash
docker exec -it docker_postgres-ckan-1 \
psql -U postgres -c "CREATE USER ckan_default WITH PASSWORD 'car2986';"

docker exec -it docker_postgres-ckan-1 \
psql -U postgres -c "CREATE DATABASE ckan_default OWNER ckan_default;"

docker exec -it docker_postgres-ckan-1 \
psql -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE ckan_default TO ckan_default;"

docker exec -it docker_postgres-ckan-1 \
psql -U postgres -c "CREATE USER datastore_default WITH PASSWORD 'car2986';"

docker exec -it docker_postgres-ckan-1 \
psql -U postgres -c "CREATE DATABASE datastore_default OWNER ckan_default ENCODING 'UTF8';"
```

---

# 7. Inicialización CKAN

## Validar tablas

```sql
\c ckan_default
\dt
```

Si no existen tablas:

```bash
docker exec -it docker_ckan-ckan-1 \
ckan -c /srv/app/ckan.ini db init

docker exec -it docker_ckan-ckan-1 \
ckan -c /srv/app/ckan.ini db upgrade

docker exec -it docker_ckan-ckan-1 \
python ckanpluginmigrate.py
```

## Migraciones Harvest

```bash
docker exec -it docker_harvest-ckan-1 \
ckan -c /srv/app/ckan.ini db upgrade

docker exec -it docker_harvest-ckan-1 \
python harvest_migrated.py
```

---

# 8. Configuración DataPusher

## Generar permisos

```bash
docker exec -u root -it docker-ckan-1 \
ckan -c /srv/app/ckan.ini datastore set-permissions > ds.sql
```

## Copiar script SQL

```bash
docker cp ds.sql docker_postgres-ckan-1:/ds.sql
```

## Ejecutar permisos

```bash
docker exec -it docker_postgres-ckan-1 \
psql -U ckan_default -d datastore_default -f /ds.sql
```

---

# 9. Crear Usuario Administrador

```bash
docker exec -it docker-ckan-1 \
ckan -c /srv/app/ckan.ini sysadmin add <name> \
email=<e-mail> password=<clave>
```

Ejemplo:

```bash
docker exec -it docker-ckan-1 \
ckan -c /srv/app/ckan.ini sysadmin add admin \
email=admin@test.com password=admin123
```

---

# 10. Crear Token DataPusher

```bash
docker exec -it docker-ckan-1 \
ckan -c /srv/app/ckan.ini user token add <name_user> datapusher
```

El token generado debe colocarse en:

```env
DATAPUSHER_API_TOKEN=
```

Ubicado en el archivo:

```text
.env
```

---

# 11. Validación de Servicios

## Validar Solr

```bash
docker exec -it docker_ckan-ckan-1 \
wget --spider -S http://docker_ckan-solr-1:8983/solr/ckan/admin/ping
```

## Validar DataPusher

```bash
docker exec -it docker_ckan-ckan-1 \
wget --spider -S http://docker_ckan-datapusher-1:8800
```

Respuesta esperada:

```text
HTTP/1.1 200 OK
```

---

# 12. Error Solr 404

Si aparece:

```text
HTTP/1.1 404 Not Found
```

Significa que el core `ckan` no fue creado correctamente.

Ejecutar nuevamente:

```bash
docker exec -u solr -it docker_ckan-solr-1 \
solr create_core -c ckan
```

---

# 13. Despliegue Kubernetes con Kind

## Crear Cluster

```bash
kind create cluster --name ckan-cluster --config kind-config.yaml
```

## Crear Namespace

```bash
kubectl create namespace ckan
```

---

# 14. Conectar PostgreSQL Docker a Kind

```bash
docker network connect kind docker_postgres-db-1
```

---

# 15. Cargar Imágenes en Kind

```bash
kind load docker-image CKAN/ckan-solr:2.10-solr9 --name ckan-cluster
kind load docker-image CKAN/ckan:2.11.4 --name ckan-cluster
kind load docker-image CKAN/harvest:2.11.4 --name ckan-cluster
kind load docker-image CKAN/postgres:15 --name ckan-cluster
kind load docker-image CKAN/redis:7 --name ckan-cluster
kind load docker-image ckan/ckan-base-datapusher:0.0.21 --name ckan-cluster
```

---

# 16. Configurar PostgreSQL Externo

Obtener IP:

```bash
docker inspect docker_postgres-db-1 | grep -A 10 "kind"
```

Actualizar:

```yaml
endpoints:
  - addresses:
      - "172.18.0.3"
```

Archivo:

```text
k8s/postgres-external.yaml
```

---

# 17. Despliegue Kubernetes

```bash
kubectl apply -f k8s/postgres-external.yaml
kubectl apply -f k8s/ckan_app.yaml
```

---

# 18. Ver Logs y Estado

## Logs

```bash
kubectl logs -l app=ckan -n ckan --tail=1000
```

## Describir Pods

```bash
kubectl describe pod -l app=ckan -n ckan
```

## Ver Pods

```bash
kubectl get pods -n ckan -o wide
```

---

# 19. Verificar Solr y DataPusher en Kubernetes

## Verificar Core Solr

```bash
kubectl exec -it <nombre-del-pod-ckan> -n ckan -- \
curl "http://solr:8983/solr/admin/cores?action=STATUS&core=ckan"
```

## Ping Solr

```bash
kubectl exec -it <nombre-del-pod-ckan> -n ckan -- \
curl -I http://solr:8983/solr/ckan/admin/ping
```

## Validar DataPusher

```bash
kubectl exec -it <nombre-del-pod-ckan> -n ckan -- \
curl -I http://datapusher:8800
```

---

# 20. Inicializar CKAN en Kubernetes

```bash
kubectl exec -it <nombre-del-pod-ckan> -n ckan -- \
ckan -c /srv/app/ckan.ini db init

kubectl exec -it <nombre-del-pod-ckan> -n ckan -- \
ckan -c /srv/app/ckan.ini db upgrade

kubectl exec -it <nombre-del-pod-ckan> -n ckan -- \
python ckanpluginmigrate.py
```

## Migraciones Harvest

```bash
kubectl exec -it <nombre-del-pod-harvest> -n ckan -- \
ckan -c /srv/app/ckan.ini db upgrade

kubectl exec -it <nombre-del-pod-harvest> -n ckan -- \
python harvest_migrated.py
```

---

# 21. Crear Usuario Admin en Kubernetes

```bash
kubectl exec -it -n ckan deployment/ckan -- bash
```

Luego:

```bash
ckan -c /srv/app/ckan.ini sysadmin add federacion_api

ckan -c /srv/app/ckan.ini user token add federacion_api federacion_api_token
```

---

# 22. Ajustar Permisos DataStore en Kubernetes

## Generar SQL

```bash
kubectl exec -it <nombre-del-pod-ckan> -- \
ckan -c /srv/app/ckan.ini datastore set-permissions > ds.sql
```

## Copiar archivo

```bash
kubectl cp ds.sql <nombre-del-pod-postgres>:/tmp/ds.sql
```

## Ejecutar permisos

```bash
kubectl exec -it <nombre-del-pod-postgres> -- \
psql -U ckan_default -d datastore_default -f /tmp/ds.sql
```

---

# 23. Validaciones Finales

Verificar:

* CKAN accesible vía navegador
* Solr respondiendo correctamente
* DataPusher operativo
* Harvest funcionando
* Bases de datos inicializadas
* Token configurado
* Pods en estado `Running`

---

# 24. Tecnologías Utilizadas

* Ubuntu 24.04
* Docker
* Docker Compose
* Kubernetes
* Kind
* PostgreSQL 15
* Redis 7
* Solr 9
* CKAN 2.11.4
* DataPusher
* Harvest

---

# 25. Autor

Proyecto desarrollado por: 

**Ingeniero Julian Marcelo Gonzalez Calderon**

Repositorio oficial:

GitHub
`https://github.com/jumargo73/k8s_ckan`




