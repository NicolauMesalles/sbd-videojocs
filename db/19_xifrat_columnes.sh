#!/bin/bash
# m3: xifrat de columnes sensibles amb AES-256-CBC (block_encryption_mode a config/mysql/xifrat.cnf)
# columnes: tutors.dni, tutors.telefon i metodes_pagament.titular (actius #5 i #7 del model d'amenaces, R09 i R15)
# cada valor es guarda com iv (16 bytes aleatoris) + text xifrat, aixi dos dni iguals no donen el mateix xifrat
# la clau surt de XIFRAT_CLAU del .env i es guarda a l'esquema seguretat, que no te permis cap rol
# (sense cometes simples a la clau)

if [ -z "$XIFRAT_CLAU" ]; then
  echo "Falta XIFRAT_CLAU al .env"
  exit 1
fi

MYSQL_PWD="$MYSQL_ROOT_PASSWORD" mysql -uroot <<SQL
-- 1. esquema per a la clau i les funcions. xifrat en repos des del principi
CREATE DATABASE seguretat DEFAULT ENCRYPTION = 'Y';
USE seguretat;

CREATE TABLE claus (
  nom VARCHAR(30) PRIMARY KEY,
  clau VARBINARY(32) NOT NULL
);

-- la clau de 256 bits es el sha-256 de XIFRAT_CLAU
INSERT INTO claus VALUES ('columnes', UNHEX(SHA2('$XIFRAT_CLAU', 256)));

DELIMITER //

CREATE FUNCTION xifrar(p_text VARCHAR(255)) RETURNS VARBINARY(512)
NOT DETERMINISTIC READS SQL DATA
BEGIN
  DECLARE v_iv BINARY(16) DEFAULT RANDOM_BYTES(16);
  IF p_text IS NULL THEN
    RETURN NULL;
  END IF;
  RETURN CONCAT(v_iv, AES_ENCRYPT(p_text, (SELECT clau FROM seguretat.claus WHERE nom = 'columnes'), v_iv));
END //

CREATE FUNCTION desxifrar(p_dada VARBINARY(512)) RETURNS VARCHAR(255) CHARSET utf8mb4
DETERMINISTIC READS SQL DATA
BEGIN
  IF p_dada IS NULL THEN
    RETURN NULL;
  END IF;
  RETURN CONVERT(AES_DECRYPT(SUBSTRING(p_dada, 17), (SELECT clau FROM seguretat.claus WHERE nom = 'columnes'), SUBSTRING(p_dada, 1, 16)) USING utf8mb4);
END //

-- "index cec" del dni: un hash amb clau que sempre dona el mateix per al mateix dni
-- serveix per mantenir el UNIQUE i per buscar un dni sense desxifrar tota la taula
CREATE FUNCTION hash_cerca(p_text VARCHAR(255)) RETURNS BINARY(32)
DETERMINISTIC READS SQL DATA
BEGIN
  RETURN UNHEX(SHA2(CONCAT(HEX((SELECT clau FROM seguretat.claus WHERE nom = 'columnes')), p_text), 256));
END //

DELIMITER ;

-- 2. tutors: dni i telefon
USE plataforma_jocs;

ALTER TABLE tutors
  ADD COLUMN dni_xifrat VARBINARY(64),
  ADD COLUMN telefon_xifrat VARBINARY(64),
  ADD COLUMN dni_cerca BINARY(32);

UPDATE tutors SET
  dni_xifrat = seguretat.xifrar(dni),
  telefon_xifrat = seguretat.xifrar(telefon),
  dni_cerca = seguretat.hash_cerca(dni);

-- es treuen les columnes en clar i les xifrades n'agafen el nom
ALTER TABLE tutors
  DROP INDEX dni,
  DROP COLUMN dni,
  DROP COLUMN telefon;

ALTER TABLE tutors
  RENAME COLUMN dni_xifrat TO dni,
  RENAME COLUMN telefon_xifrat TO telefon;

ALTER TABLE tutors
  MODIFY dni VARBINARY(64) NOT NULL,
  MODIFY dni_cerca BINARY(32) NOT NULL,
  ADD UNIQUE (dni_cerca);

-- 3. metodes_pagament: titular
ALTER TABLE metodes_pagament ADD COLUMN titular_xifrat VARBINARY(160);
UPDATE metodes_pagament SET titular_xifrat = seguretat.xifrar(titular);
ALTER TABLE metodes_pagament DROP COLUMN titular;
ALTER TABLE metodes_pagament RENAME COLUMN titular_xifrat TO titular;
ALTER TABLE metodes_pagament MODIFY titular VARBINARY(160) NOT NULL;
SQL
# si alguna sentencia falla, mysql no ha d'arrencar a mitges: l'entrypoint s'atura aqui
[ $? -eq 0 ] || exit 1
