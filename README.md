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
docker compose up -d 

Contenedor de la APP
cd /srv/k8s_ckan/docker
docker compose up -d 

Docker ps -a (visualizacion del sistema) 

Todos los contenedores deben mostrar Up (healthy)

configurando cores
en el contenedor creamos el core de ckan
docker exec -u solr -it docker-solr-1 solr create_core -c ckan

Creamos del core para harvest
docker exec -u root -it docker-solr-1 mkdir -p /var/solr/data/ckan_harvest
docker exec -u root -it docker-solr-1 cp -r /var/solr/data/ckan/conf /var/solr/data/ckan_harvest/
docker exec -u root -it docker-solr-1 bash -c "echo 'name=ckan_harvest' > /var/solr/data/ckan_harvest/core.properties"
docker exec -u root -it docker-solr-1 chown -R solr:solr /var/solr/data/ckan_harvest
docker restart docker-solr-1
docker exec -it docker-solr-1 curl "http://localhost:8983/solr/admin/cores?action=STATUS&core=ckan_harvest"


comandos basicos
Copiar un archivo al contenedor (ejemplo ckan)
docker cp <path_origen> <container_name>:< path_destino>

docker exec -it docker_postgres-ckan-1 psql -U postgres

validaciones (antes de cargar la pagina)
docker exec -it docker_postgres-ckan-1 psql -U postgres
\l muestra las BD creadas

Si no aparecen las BD de ckan_default y datastore_default

docker exec -it docker_postgres-ckan-1 sql -U postgres -c "CREATE USER ckan_default WITH PASSWORD 'car2986';"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "CREATE DATABASE ckan_default OWNER ckan_default;"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "GRANT ALL PRIVILEGES ON DATABASE ckan_default TO ckan_default;"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "CREATE USER datastore_default WITH PASSWORD 'car2986';"
docker exec -it docker_postgres-ckan-1 psql -U postgres -c "CREATE DATABASE datastore_default OWNER ckan_default ENCODING 'UTF8';"

si aparece las BD ckan_default y datastore_default

\c ckan_default
\dt desplegar las tablas 
\q salir del motor
 
si no sale tablas debemos inicializar
docker exec -it docker-ckan-1 ckan -c /srv/app/ckan.ini db init
docker exec -it docker-ckan-1 ckan -c /srv/app/ckan.ini db upgrade

Migracion de la extension personalizada
docker exec -it docker-ckan-1 /srv/app/bin/python3 /srv/app/config/ckanpluginmigrate.py 

configurar permisos datapusher
docker exec -u root -it docker-ckan-1 ckan -c /srv/app/ckan.ini datastore set-permissions > ds.sql
docker cp ds.sql docker_postgres-ckan-1:/ds.sql
docker exec -it docker_postgres-ckan-1 psql -U ckan_default -d datastore_default -f /ds.sql


Mirar si el usuario federacion_api existe que se usa para el servicio de datapusher
docker exec -it docker-ckan-1 ckan -c /srv/app/ckan.ini user list

si no existe federacion_api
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


Resultado esperado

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

Montando en Kibernate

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


#se despliega el contenedor
kubectl apply -f k8s/ckan_app.yaml

#Validamos la IP que Kubernate le asigno
docker inspect docker_postgres-db-1 | grep -A 10 "kind"

y se la asignamos en la linea 
endpoints:
  - addresses:
      - "172.18.0.3" # <-- Coloca aquí la IP de tu PC en el archivo  postgres-external.yaml
	  
kubectl apply -f k8s/postgres-external.yaml


#Borra el clúster actual:
kind delete cluster --name ckan-dev
#Crea las carpetas físicas en tu PC (si no existen):
sudo mkdir -p /srv/docker_ckan/mis-datos/postgres-data /srv/docker_ckan/mis-datos/storage /srv/docker_ckan/mis-datos/solr /srv/docker_ckan/mis-datos/redis

#Se aplican los permisos
sudo chmod -R 777 /srv/docker_ckan

# Ajustamos permisos para Solr (usa el usuario 898 por defecto)
sudo chown -R 898:898 /srv/docker_ckan/mis-datos/solr

#Crea el clúster con la config de Kind:
kind create cluster --name ckan-cluster --config kind-config.yaml
#Verifica el puente antes de seguir:
docker exec -it ckan-dev-control-plane ls -ld /mnt/postgres-db


datos importantes (manejando varios cluster)
Cómo manejar múltiples clústeres
kubectl config get-contexts

Cambiar al otro clúster:
kubectl config use-context nombre-del-otro-contexto

Confirmar el cambio:
kubectl cluster-info





#se despliega el contenedor
kubectl apply -f k8s/postgres-external.yaml
kubectl apply -f k8s/ckan_app.yaml

#ver errores de un contenedor (ejemplo postgres
kubectl logs -l app=ckan -n ckan --tail=1000
kubectl describe pod -l app=ckan -n ckan


#validar si esta corriendo
kubectl get pods -n ckan -o wide

#entrar al contenedor
kubectl exec -it -n ckan deployment/postgres -- bash

#Bajar todo el Stack (Kubectl)
kubectl scale deployment --all --replicas=0 -n ckan

#ingresar a postgress
psql -U ckan_default
conandos utiles
\l para desplegar el contenido de BD
\d Name_table visualiza su estrutura
\dt muestra las tablas de la base de datos

script a ejecutar

    CREATE USER ckan_default WITH PASSWORD 'car2986';  
    CREATE DATABASE ckan_default OWNER ckan_default; 
    GRANT ALL PRIVILEGES ON DATABASE ckan_default TO ckan_default;
    CREATE USER datastore_default WITH PASSWORD 'car2986';
    CREATE DATABASE datastore_default OWNER ckan_default ENCODING 'UTF8';
	
	
#configurar el datapusher
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- ckan -c /srv/app/ckan.ini datastore set-permissions > ds.sql
kubectl cp ds.sql postgres-69f77f9df7-tkgnk:/tmp/ds.sql -n ckan
kubectl exec -it postgres-69f77f9df7-tkgnk -n ckan -- psql -U ckan_default -d datastore_default -f /tmp/ds.sql

#crear usuario admin y toker
kubectl exec -it -n ckan deployment/ckan -- bash
ckan -c /srv/app/ckan.ini sysadmin add federacion_api
ckan -c /srv/app/ckan.ini user token add federacion_api federacion_api_token

#note el resultado de comando colocarlo en el archivo de configuracion en la etiqueta ckan.datapusher.api_token


#validar servicios
#permisos (Datastore)
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- ckan -c /srv/app/ckan.ini datastore set-permissions | kubectl exec -i postgres-69f77f9df7-tkgnk -n ckan -- psql -U ckan_default

#Base de Datos (Postgres)
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- curl -v postgres:5432


#Verificar el Core de Solr
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- curl "http://solr:8983/solr/admin/cores?action=STATUS&core=ckan"
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- curl -I http://solr:8983/solr/ckan/admin/ping

#Inicializar la Base de Datos (Paso Obligatorio)
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- ckan -c /srv/app/ckan.ini db init

#Prueba de conexión desde el Pod de CKAN
kubectl exec -it ckan-8498874cd5-r4g7c -n ckan -- curl -I http://datapusher:8800

	
#reiniciar el contenedor si  no existe cambios en el yaml
kubectl delete deployment postgres -n ckan	(crear uno nuevo)

#bajar el contenedor (ideal)
scale deployment postgres --replicas=0 -n ckan

#subir el contenedor
scale deployment postgres --replicas=1 -n ckan

#bajar el namespace
kubectl scale deployments --all --replicas=0 -n ckan

#subir el namespace
kubectl scale deployments --all --replicas=1 -n ckan
	
#baja el nodo
docker stop ckan-dev-control-plane

#sube el nodo
docker start ckan-dev-control-plane

#inspeccionar dentro de postgres
kubectl exec -it $(kubectl get pod -l app=postgres -n ckan -o name) -n ckan -- df -h /var/lib/postgresql/data
	
#Verificar el "Puente" en el Nodo de Kind
docker exec -it ckan-dev-control-plane ls -lh /mnt/postgres-db

#El "Falso Vínculo" (PV no conectado al PVC)
kubectl get pvc postgres-pvc -n ckan

#Cada vez que apagues tu PC o reinicies el entorno, solo asegúrate de que el contexto de Kubernetes apunte a Kind:
kubectl cluster-info --context kind-ckan-dev

#eliminar
kubectl delete pv solr-pv --timeout=5s || kubectl patch pv solr-pv -p '{"metadata":{"finalizers":null}}'
kubectl delete pv redis-pv --timeout=5s || kubectl patch pv redis-pv -p '{"metadata":{"finalizers":null}}'
kubectl delete pvc solr-pvc -n ckan --timeout=5s || kubectl patch pvc solr-pvc -n ckan -p '{"metadata":{"finalizers":null}}'
kubectl delete pvc redis-pvc -n ckan --timeout=5s || kubectl patch pvc redis-pvc -n ckan -p '{"metadata":{"finalizers":null}}'

# Verifica el Namespace actual
kubectl get pvc --all-namespaces

#crear carpetas en el nodo
docker exec -it ckan-dev-control-plane mkdir -p /mnt/solr
docker exec -it ckan-dev-control-plane chmod 777 /mnt/solr

#Revisa el estado de la unión
kubectl get pv solr-pv
kubectl describe pvc solr-pvc -n ckan
kubectl get pvc -n ckan mostrar todo

#¿En qué namespace tienes corriendo el pod de Solr actualmente?  
kubectl get pods --all-namespaces | grep solr.

#abril el tunel
kubectl port-forward --address 0.0.0.0 -n ckan deployment/ckan 8082:5000



#instalar metrica
set image deployment/metrics-server -n kube-system metrics-server=registry.k8s.io/metrics-server/metrics-server:v0.6.4 deployment.apps/metrics-server image updated
docker pull registry.k8s.io/metrics-server/metrics-server:v0.6.4
kind load docker-image registry.k8s.io/metrics-server/metrics-server:v0.6.4 --name ckan-dev
kubectl apply -f metrics-server-kind.yaml
kubectl get pods -n kube-system -l k8s-app=metrics-server
kubectl describe pod -n kube-system -l k8s-app=metrics-server


kubectl delete deployment metrics-server -n kube-system --ignore-not-found
kubectl delete serviceaccount metrics-server -n kube-system --ignore-not-found

#Limpieza de procesos previos
kubectl delete deployments,services,pvc,pv --all -n ckan --ignore-not-found


#Corregir permisos en el Nodo
docker exec -it ckan-dev-control-plane chown -R 8983:8983 /var/local/solr-storage

#validar consumo
docker stats ckan-dev-control-plane


Eliminar un deployment en un namespace en este caso ckan
kubectl delete deployment ckan-harvest-fetch -n ckan
kubectl delete deployment ckan-harvest-gather -n ckan
kubectl delete deployment harvest -n ckan
kubectl delete deployment harvest-worker -n ckan
kubectl delete deployment  datapusher-local -n ckan


#Inspecccionar Gateway Kubernate
docker network inspect kind | grep Gateway


#verify the network path:
kubectl get endpointslice -n ckan


#find the exact IP 
docker inspect docker_postgres-db-1 | grep IPAddress


#eliminar endpointslice
kubectl delete endpointslice -n ckan -l kubernetes.io/service-name=postgres-external

#alistar endpointslice
kubectl get endpointslice -n ckan


#borrar svc
kubectl delete svc postgres-external -n ckan

#reiniciar pod
kubectl rollout restart deployment ckan -n ckan

#ver nodo
kubectl get nodes -o wide