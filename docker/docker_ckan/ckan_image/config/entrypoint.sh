#!/bin/bash
set -e # Detiene el script si algo falla

# 1. Esperar a que la DB esté lista (Opcional pero recomendado)
# Puedes usar herramientas como 'pg_isready' o un simple sleep

# 2. Mantenimiento de Base de Datos
echo "Actualizando Base de Datos..."
ckan -c /srv/app/ckan.ini db init || true
ckan -c /srv/app/ckan.ini db upgrade || true
/srv/app/bin/python3 /srv/app/config/ckanpluginmigrate.py || echo "Migración de plugins saltada"

# 3. Limpieza y compilación de Assets
echo "Compilando assets..."
rm -rf /srv/app/src/ckan/ckan/public/webassets/* || true
ckan -c /srv/app/ckan.ini asset build || true

# 4. Permisos de archivos
echo "Ajustando permisos..."
chmod -R 775 /var/lib/ckan/webassets || true
chmod -R 775 /var/lib/ckan/storage || true

# 5. Gestión de Usuario y Token
echo "Configurando usuario sysadmin..."

# Creamos el usuario (si existe, el '|| true' evita que el script se detenga)
ckan -c /srv/app/ckan.ini sysadmin add federacion_api email=admin@ejemplo.com password=temporal_pass || true

# Asociamos el Rol de superusuario (si existe, rol '|| true' evita que el script se detenga)
ckan -c /srv/app/ckan.ini sysadmin add federacion_api || true

echo "Generando API Token..."
# Capturamos el token. Usamos awk para mayor compatibilidad si grep falla
export DATAPUSHER_API_TOKEN=$(ckan -c /srv/app/ckan.ini user token add federacion_api | grep "Token:" | awk '{print $2}')

echo "Token generado: $DATAPUSHER_API_TOKEN"

# 6. Ejecutar el comando final (uWSGI)
echo "Iniciando CKAN..."
exec "$@"
