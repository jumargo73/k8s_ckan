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

RUN /srv/app/bin/pip install --upgrade pip uwsgi wheel Werkzeug==2.2.3 rdflib rdflib-jsonld setuptools==65.5.1 rdflib==6.3.2 rdflib-jsonld==0.6.2
RUN /srv/app/bin/pip install Flask==2.3.3 


#instalacion de ckan
RUN /srv/app/bin/pip install -r ckan/requirements.txt
RUN /srv/app/bin/pip install -e ckan

RUN /srv/app/bin/pip install -r ckanext-envvars/dev-requirements.txt
RUN /srv/app/bin/pip install -e ckanext-envvars

RUN git clone https://github.com/ckan/ckanext-harvest.git
RUN cp -r ckanext-harvest/ckanext/harvest /srv/app/src/ckan/ckanext/harvest
RUN /srv/app/bin/pip install -r ckanext-harvest/requirements.txt
RUN /srv/app/bin/pip install -e ckanext-harvest

RUN git clone https://github.com/ckan/ckanext-dcat.git
RUN cp -r ckanext-dcat/ckanext/dcat /srv/app/src/ckan/ckanext/dcat
RUN /srv/app/bin/pip install -r ckanext-dcat/requirements.txt
RUN /srv/app/bin/pip install -e ckanext-dcat


WORKDIR /srv/app
COPY ./deployment  /srv/app/deployment
COPY ./config/harvest_migrated.py  /srv/app/harvest_migrated.py

COPY ckan.ini   /srv/app/

# Crear el grupo ckan y añadir el usuario existente a él
RUN groupadd -r ckan && usermod -aG ckan ckan


# IMPORTANTE: Permisos para las carpetas donde CKAN escribe (subidas de archivos)
RUN mkdir -p /var/lib/ckan/storage /var/lib/ckan/webassets && \
    chown -R ckan:ckan /var/lib/ckan
	
RUN chown -R ckan:ckan /srv/app/deployment 	
	
RUN chown -R ckan:ckan /srv/app/src /srv/app/ckan.ini		

# Cambiar al usuario ckan
USER ckan

EXPOSE 6000

CMD ["/srv/app/bin/uwsgi", "--ini", "/srv/app/deployment/ckan-uwsgi.ini"]
