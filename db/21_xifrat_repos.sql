-- m3: xifrat en repos (tablespace de innodb) amb component_keyring_file
-- nomes les taules amb dades confidencials o restringides segons la classificacio de m0
-- jocs, objectes i rols son publiques i no es xifren (no cal pagar el cost si no hi ha res a protegir)

USE plataforma_jocs;

-- les taules noves que es facin a partir d'ara en aquest esquema ja neixen xifrades
ALTER SCHEMA plataforma_jocs DEFAULT ENCRYPTION = 'Y';

ALTER TABLE tutors ENCRYPTION = 'Y';
ALTER TABLE usuaris ENCRYPTION = 'Y';
ALTER TABLE metodes_pagament ENCRYPTION = 'Y';
ALTER TABLE recarregues ENCRYPTION = 'Y';
ALTER TABLE compres ENCRYPTION = 'Y';
ALTER TABLE missatges ENCRYPTION = 'Y';
ALTER TABLE denuncies ENCRYPTION = 'Y';

-- el tablespace mysql guarda els comptes i els hashos de les seves contrasenyes
ALTER TABLESPACE mysql ENCRYPTION = 'Y';
