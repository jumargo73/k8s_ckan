from alembic.config import Config
from alembic import command
import os

migration_path = "/srv/app/src/ckan/ckanext/ckanplugin/migration/ckan"

cfg = Config(os.path.join(migration_path, "alembic.ini"))

# PON TU URL REAL AQUÍ
cfg.set_main_option("sqlalchemy.url", "postgresql://ckan_default:K8#v2$mP9!Zq*5tX@docker_postgres-db-1:5432/ckan_default")

command.upgrade(cfg, "head")