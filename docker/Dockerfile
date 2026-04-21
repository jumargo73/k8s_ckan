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
RUN mkdir -p /srv/app/src/ckan
RUN python3 -m venv /srv/app/

WORKDIR /srv/app/src 

RUN /srv/app/bin/pip install --upgrade pip wheel setuptools==65.5.1 Werkzeug==2.2.3
RUN /srv/app/bin/pip install Flask==2.3.3 

#instalacion de ckan
RUN /srv/app/bin/pip install -r ckan/requirements.txt
RUN /srv/app/bin/pip install -e ckan

RUN git clone https://github.com/ckan/ckanext-geoview
RUN /srv/app/bin/pip install -e ckanext-geoview

RUN git clone https://github.com/ckan/ckanext-scheming.git
RUN /srv/app/bin/pip install -r ckanext-scheming/test-requirements.txt
RUN /srv/app/bin/pip install -e ckanext-scheming

RUN git clone https://github.com/ckan/ckanext-spatial
RUN /srv/app/bin/pip install -r ckanext-spatial/requirements.txt
RUN /srv/app/bin/pip install -e ckanext-spatial

RUN /srv/app/bin/pip install -r ckanext-envvars/dev-requirements.txt
RUN /srv/app/bin/pip install -e ckanext-envvars

COPY ./src/ckanext-ckanplugin /srv/app/src/ckanext-ckanplugin
COPY ./src/ckanext-ckanplugin/ckanext/ckanplugin /srv/app/src/ckan/ckanext/ckanplugin

RUN /srv/app/bin/pip install -r ckanext-ckanplugin/requirements.txt
RUN /srv/app/bin/pip install -e ckanext-ckanplugin


COPY ckan.ini /srv/app/ckan.ini

# Permisos

WORKDIR /srv/app

ENV CKAN_INI=/srv/app/ckan.ini

CMD ["ckan", "-c", "/srv/app/ckan.ini", "run", "--host", "0.0.0.0", "--port", "5000"]
