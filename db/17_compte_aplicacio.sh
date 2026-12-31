#!/bin/bash
# m3: compte de mysql de l'aplicacio
# nomes es pot connectar des de la xarxa de docker del projecte (172.30.0.0/24, fixada al compose), mai amb '%' (CIS 7.6)
# i sempre amb tls. els permisos li arriben pel rol_aplicacio (15_rbac.sql i 16_vistes_app.sql)
# la contrasenya surt de APP_DB_PASSWORD del .env (sense cometes simples)

if [ -z "$APP_DB_PASSWORD" ]; then
  echo "Falta APP_DB_PASSWORD al .env"
  exit 1
fi

MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot plataforma_jocs <<SQL
CREATE USER 'app_jocs'@'172.30.0.%' IDENTIFIED BY '$APP_DB_PASSWORD' REQUIRE SSL;
GRANT rol_aplicacio TO 'app_jocs'@'172.30.0.%';
SET DEFAULT ROLE rol_aplicacio TO 'app_jocs'@'172.30.0.%';
SQL
# si falla (per exemple, la contrasenya no compleix la politica), mysql no ha d'arrencar a mitges
[ $? -eq 0 ] || exit 1
