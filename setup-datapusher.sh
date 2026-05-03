#!/bin/bash

# 1. Esperar a que CKAN esté respondiendo (Puerto 5000)
echo "Esperando a que CKAN inicie..."
until $(curl --output /dev/null --silent --head --fail http://ckan:5000); do
    printf '.'
    sleep 5
done

echo -e "\n[1/4] Generando permisos del DataStore..."
docker exec -u root ckan_docker-ckan-1 ckan -c /srv/app/ckan.ini datastore set-permissions > ds.sql

echo "[2/4] Aplicando permisos en la base de datos..."
docker cp ds.sql ckan_docker-db-1:/ds.sql
docker exec ckan_docker-db-1 psql -U ckan_default -d datastore_default -f /ds.sql

echo "[3/4] Creando usuario sysadmin..."
# El comando 'sysadmin add' a veces pide confirmación, usamos '|| true' por si ya existe
docker exec ckan_docker-ckan-1 ckan -c /srv/app/ckan.ini sysadmin add federacion_api || echo "Usuario ya existe."

echo "[4/4] Generando Token de API..."
# Capturamos el token eliminando espacios y texto sobrante
RAW_TOKEN=$(docker exec ckan_docker-ckan-1 ckan -c /srv/app/ckan.ini user token add federacion_api federacion_api_token | grep 'Token:' | awk '{print $2}')

if [ -z "$RAW_TOKEN" ]; then
    echo "ERROR: No se pudo generar el token."
    exit 1
fi

echo "TOKEN GENERADO: $RAW_TOKEN"

# 5. Inyectar el Token en DataPusher (si el contenedor ya está corriendo)
# Suponiendo que el setting se llama DATAPUSHER_API_TOKEN en el archivo de configuración
docker exec -u root ckan_docker-datapusher-1 sed -i "s/YOUR_API_KEY/$RAW_TOKEN/g" /srv/app/datapusher-src/deployment/datapusher_settings.py

echo "Reiniciando DataPusher para aplicar cambios..."
docker restart ckan_docker-datapusher-1
