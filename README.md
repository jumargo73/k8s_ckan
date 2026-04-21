#Borra el clúster actual:
kind delete cluster --name ckan-dev
#Crea las carpetas físicas en tu PC (si no existen):
sudo mkdir -p /srv/docker_ckan/mis-datos/postgres-data /srv/docker_ckan/mis-datos/storage /srv/docker_ckan/mis-datos/solr /srv/docker_ckan/mis-datos/redis

#Se aplican los permisos
sudo chmod -R 777 /srv/docker_ckan

# Ajustamos permisos para Solr (usa el usuario 898 por defecto)
sudo chown -R 898:898 /srv/docker_ckan/mis-datos/solr

#Crea el clúster con la config de Kind:
kind create cluster --name ckan-dev --config kind-config.yaml
#Verifica el puente antes de seguir:
docker exec -it ckan-dev-control-plane ls -ld /mnt/postgres-db

#crear un namespace
kubectl create namespace ckan

#se descargan las imagenes 
docker pull postgres:16
docker pull ckan/ckan-solr:2.9-solr8
docker pull redis:6.2-alpine
docker pull ckan/ckan-base-datapusher:0.0.21

#se carga la Nodo las imagenes descargadas
kind load docker-image postgres:16 --name ckan-dev
kind load docker-image ckan/ckan-solr:2.9-solr8 --name ckan-dev
kind load docker-image redis:6.2-alpine --name ckan-dev
kind load docker-image ckan/ckan-base-datapusher:0.0.21 --name ckan-dev
kind load docker-image ckan:2.11 --name ckan-dev

#se despliega el contenedor
kubectl apply -f k8s/postgres.yaml
kubectl apply -f k8s/solr.yaml
kubectl apply -f k8s/redis.yaml

#ver errores de un contenedor (ejemplo postgres
kubectl logs -n ckan deployment/postgres
kubectl logs -f -n ckan -l app=solr
kubectl describe pod -l app=postgres -n ckan
kubectl logs ckan-8498874cd5-r4g7c -n ckan --tail=50 -f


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
kubectl delete deployment postgres -n ckan	

#bajar el contenedor
scale deployment postgres --replicas=0 -n ckan

#subir el contenedor
scale deployment postgres --replicas=0 -n ckan
	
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