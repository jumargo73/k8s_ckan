implementacion

Destro del servidor en nuestro caso se hizo sobre Ubunto 24.4 nos ubicamos en la carpera /srv
 
Bajamos la APP desde GitHup
git clone https://github.com/jumargo73/k8s_ckan.git

cd /srv/k8s_ckan/docker/ 

creando las imagenes  	

docker build -t CKAN/postgres:15  -f docker_postgres/postgres-image/Dockerfile docker_postgres/postgres-image 
docker build -t CKAN/redis:7 -f docker_redis/redis-image/Dockerfile docker_redis/redis-image 
docker build -t CKAN/ckan-solr:2.10-solr9 -f docker_solr/solr_image/Dockerfile docker_solr/solr_image 
docker build -t ckan/ckan-base-datapusher:0.0.21 -f docker_datapusher/datapusher_images/Dockerfile docker_datapusher/datapusher_images
docker build -t CKAN/ckan:2.11.4 -f docker_ckan/ckan_image/Dockerfile docker_ckan/ckan_image
docker build -t CKAN/harvest:2.11.4 -f docker_harvest/harvest_image/Dockerfile docker_harvest/harvest_image

Si estamos trabajando con docker 

Subimos el contenedor de la BD

cd /srv/k8s_ckan/docker/docker_postgres
docker compose -f docker_harvest/docker-compose.yml up -d 

Contenedor de la APP
cd /srv/k8s_ckan/docker
docker compose -f docker-compose-ckan.yml up -d 
docker compose -f docker-compose-harvert.yml up -d 

Docker ps -a (visualizacion del sistema) 

Todos los contenedores deben mostrar Up (healthy)

#Configurando cores
en el contenedor creamos el core de ckan
docker exec -u solr -it docker-solr-1 solr create_core -c ckan

#Creamos del core para harvest
docker exec -u root -it docker-solr-1 mkdir -p /var/solr/data/ckan_harvest
docker exec -u root -it docker-solr-1 cp -r /var/solr/data/ckan/conf /var/solr/data/ckan_harvest/
docker exec -u root -it docker-solr-1 bash -c "echo 'name=ckan_harvest' > /var/solr/data/ckan_harvest/core.properties"
docker exec -u root -it docker-solr-1 chown -R solr:solr /var/solr/data/ckan_harvest
docker restart docker-solr-1
docker exec -it docker-solr-1 curl "http://localhost:8983/solr/admin/cores?action=STATUS&core=ckan_harvest"

docker exec -it docker_postgres-ckan-1 psql -U postgres

#validaciones (antes de cargar la pagina)
docker exec -it docker_postgres-ckan-1 psql -U postgres
\l muestra las BD creadas

#Si no aparecen las BD de ckan_default y datastore_default

docker exec -it docker_postgres-ckan-1 sql -U postgres -c "CREATE USER ckan_default WITH PASSWORD 'car2986';"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "CREATE DATABASE ckan_default OWNER ckan_default;"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE ckan_default TO ckan_default;"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "CREATE USER datastore_default WITH PASSWORD 'car2986';"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "CREATE DATABASE datastore_default OWNER ckan_default ENCODING 'UTF8';"

#Si aparece las BD ckan_default y datastore_default

\c ckan_default
\dt desplegar las tablas 
\q salir del motor
 
#Si no sale tablas debemos inicializar
docker exec -it docker-ckan-1 ckan -c /srv/app/ckan.ini db init
docker exec -it docker-ckan-1 ckan -c /srv/app/ckan.ini db upgrade

#Migracion de la extension personalizada
docker exec -it docker-ckan-1 /srv/app/bin/python3 /srv/app/config/ckanpluginmigrate.py 

#configurar permisos datapusher
docker exec -u root -it docker-ckan-1 ckan -c /srv/app/ckan.ini datastore set-permissions > ds.sql
docker cp ds.sql docker_postgres-ckan-1:/ds.sql
docker exec -it docker_postgres-ckan-1 psql -U ckan_default -d datastore_default -f /ds.sql

# Creamos el usuario (si existe, el '|| true' evita que el script se detenga)
docker exec -it docker-ckan-1 ckan -c /srv/app/ckan.ini sysadmin add <name> email=<e-mail> password=<clave> 
<name> nombre del usuario
<e-mail> correo asociado al usuario
<clave> =password

# Asociamos el Rol de superusuario (si existe, rol '|| true' evita que el script se detenga)
docker exec -it docker-ckan-1  ckan -c /srv/app/ckan.ini sysadmin add <name> 


docker exec -it docker-ckan-1 ckan -c /srv/app/ckan.ini user token add <name_user> datapusher

eso generara un valor token la cual lo agregas a la variable  DATAPUSHER_API_TOKEN  ubucado en el archivo .env


validar si se crearon las BD cuando sube el contenedor de postgress
 docker exec -it docker_postgres-db-1 psql -U postgres

\l  Visualizar BD 
\c  ckan_default 
\dt (visualizar las BD)
\q para salir de BD 


Validar Servicios
docker exec -it docker-ckan-1 wget --spider -S http://docker-solr-1:8983/solr/admin/ping
docker exec -it docker-ckan-1 wget --spider -S http://docker-datapusher-1:8800

HTTP request sent, awaiting response...
  HTTP/1.1 200 OK

si sale en el solr este error 
HTTP request sent, awaiting response...
  HTTP/1.1 404 Not Found
  Content-Security-Policy: default-src 'none'; base-uri 'none'; connect-src 'self'; form-action 'self'; font-src 'self'; frame-ancestors 'none'; img-src 'self' data:; media-src 'self'; style-src 'self' 'unsafe-inline'; script-src 'self'; worker-src 'self';
  X-Content-Type-Options: nosniff
  X-Frame-Options: SAMEORIGIN
  X-XSS-Protection: 1; mode=block
  Cache-Control: must-revalidate,no-cache,no-store
  Last-Modified: Fri, 18 Jul 2025 21:16:51 GMT
  Content-Type: text/html
  Accept-Ranges: bytes
  Content-Length: 96
Remote file does not exist -- broken link!!!

Es que no se creo el core
docker exec -it docker-solr-1 solr create_core -c ckan

#Montando en Kibernate

#Crea el clúster con la config de Kind:
kind create cluster --name ckan-cluster --config kind-config.yaml

#crear un namespace
kubectl create namespace ckan

# Conectamos la BD de docker donde esta la BD al Nodo de Kubernate
docker network connect kind docker_postgres-db-1


#se carga la Nodo las imagenes descargadas
kind load docker-image CKAN/ckan-solr:2.10-solr9 --name ckan-cluster
kind load docker-image CKAN/ckan:2.11.4 --name ckan-cluster
kind load docker-image CKAN/harvest:2.11.4 --name ckan-cluster
kind load docker-image CKAN/postgres:15 --name ckan-cluster
kind load docker-image CKAN/redis:7 --name ckan-cluster
kind load docker-image ckan/ckan-base-datapusher:0.0.21 --name ckan-cluster

#Validamos la IP que Kubernate le asigno
docker inspect docker_postgres-db-1 | grep -A 10 "kind"

y se la asignamos en la linea 
endpoints:
  - addresses:
      - "172.18.0.3" # <-- Coloca aquí la IP de tu PC en el archivo  postgres-external.yaml
	  
ubicado en k8s/postgres-external.yaml

#se despliega el contenedor
kubectl apply -f k8s/postgres-external.yaml
kubectl apply -f k8s/ckan_app.yaml

#ver errores de un contenedor (ejemplo postgres
kubectl logs -l app=ckan -n ckan --tail=1000
kubectl describe pod -l app=ckan -n ckan

#validar si esta corriendo
kubectl get pods -n ckan -o wide

#crear usuario admin y toker
kubectl exec -it -n ckan deployment/ckan -- bash
ckan -c /srv/app/ckan.ini sysadmin add federacion_api
ckan -c /srv/app/ckan.ini user token add federacion_api federacion_api_token

#note el resultado de comando colocarlo en el archivo de configuracion en la etiqueta ckan.datapusher.api_token

#Verificar el Core de Solr
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- curl "http://solr:8983/solr/admin/cores?action=STATUS&core=ckan"
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- curl -I http://solr:8983/solr/ckan/admin/ping
#Prueba de conexión desde el Pod de CKAN
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- curl -I http://datapusher:8800

#Inicializar la Base de Datos (Paso Obligatorio)
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- ckan -c /srv/app/ckan.ini db init
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- ckan -c /srv/app/ckan.ini db upgrade


