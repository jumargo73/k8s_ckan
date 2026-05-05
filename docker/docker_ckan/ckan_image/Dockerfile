FROM ckan/ckan-base:2.11

USER root

ENV APP_DIR=/srv/app
ENV PATH="${APP_DIR}/bin:$PATH"




RUN apt-get update && apt-get install -y \
    nano \
    curl \
	python3-dev \
	libpq-dev \
	python3-pip \
	python3-venv \
    && rm -rf /var/lib/apt/lists/*

# Crear carpetas
RUN mkdir -p /srv/app/src
ENV CKAN_HOME=srv/app/src 
RUN mkdir -p /srv/app/src/ckan
RUN python3 -m venv /srv/app/


WORKDIR /srv/app/src 

RUN /srv/app/bin/pip install --upgrade pip uwsgi wheel setuptools==65.5.1 Werkzeug==2.2.3
RUN /srv/app/bin/pip install Flask==2.3.3 

#instalacion de ckan
RUN /srv/app/bin/pip install -r ckan/requirements.txt
RUN /srv/app/bin/pip install -e ckan

RUN git clone https://github.com/ckan/ckanext-geoview
RUN cp -r ckanext-geoview/ckanext/geoview ckan/ckanext/
RUN /srv/app/bin/pip install -e ckanext-geoview

RUN git clone https://github.com/ckan/ckanext-scheming.git
RUN cp -r ckanext-scheming/ckanext/scheming ckan/ckanext
RUN /srv/app/bin/pip install -r ckanext-scheming/test-requirements.txt
RUN /srv/app/bin/pip install -e ckanext-scheming

RUN git clone https://github.com/ckan/ckanext-spatial
RUN cp -r ckanext-spatial/ckanext/spatial ckan/ckanext
RUN /srv/app/bin/pip install -r ckanext-spatial/requirements.txt
RUN /srv/app/bin/pip install -e ckanext-spatial

RUN /srv/app/bin/pip install -r ckanext-envvars/dev-requirements.txt
RUN /srv/app/bin/pip install -e ckanext-envvars

RUN git clone https://github.com/jumargo73/ckanext-ckanplugin.git
RUN cp -r ckanext-ckanplugin/ckanext/ckanplugin ckan/ckanext
RUN /srv/app/bin/pip install -r ckanext-ckanplugin/requirements.txt
RUN /srv/app/bin/pip install -e ckanext-ckanplugin

COPY ./config/ckanpluginmigrate.py /srv/app/ckanpluginmigrate.py
COPY ./deployment  /srv/app/deployment



COPY ./config/entrypoint.sh /srv/app/config/entrypoint.sh
RUN sed -i 's/\r$//' /srv/app/config/entrypoint.sh
RUN chmod +x /srv/app/config/entrypoint.sh

COPY ./config/ckanpluginmigrate.py /srv/app/config/ckanpluginmigrate.py
RUN sed -i 's/\r$//' /srv/app/config/ckanpluginmigrate.py
RUN chmod +x /srv/app/config/ckanpluginmigrate.py

WORKDIR /srv/app

COPY ./deployment  /srv/app/deployment
COPY ./config/ckanpluginmigrate.py  /srv/app/ckanpluginmigrate.py
COPY ckan.ini   /srv/app/

# Crear el grupo ckan y añadir el usuario existente a él
RUN groupadd -r ckan && usermod -aG ckan ckan


# IMPORTANTE: Permisos para las carpetas donde CKAN escribe (subidas de archivos)
RUN mkdir -p /var/lib/ckan/storage /var/lib/ckan/webassets && \
    chown -R ckan:ckan /var/lib/ckan
	
RUN chown -R ckan:ckan /srv/app/config && \
	chown -R ckan:ckan /srv/app/deployment 

RUN chown -R ckan:ckan /srv/app/src /srv/app/ckan.ini		

# Cambiar al usuario ckan
USER ckan

EXPOSE 5000

CMD ["/srv/app/bin/uwsgi", "--ini", "/srv/app/deployment/ckan-uwsgi.ini"]
