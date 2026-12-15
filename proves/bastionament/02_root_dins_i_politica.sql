-- root ha de poder entrar des de dins del contenidor, i nomes ha d'existir root@localhost (cap root@%)
SELECT CURRENT_USER();
SELECT user, host FROM mysql.user WHERE user = 'root';

-- ara contrasenyes febles, cap es una contrasenya de veritat, totes han de donar error pk no compleixen la politica

-- massa curta i sense complexitat
CREATE USER 'prova_feble'@'localhost' IDENTIFIED BY 'abc123';

-- llarga pero porta una paraula del diccionari (password)
CREATE USER 'prova_feble2'@'localhost' IDENTIFIED BY 'Password-Segura-2026!';

-- no porta simbols
CREATE USER 'prova_feble3'@'localhost' IDENTIFIED BY 'ContrasenyaLlarga2026';

-- la politica de contrasenyes q esta activa
SHOW VARIABLES LIKE 'validate_password.%';

-- aqui hem de mirar q ningu te privilegis de mes, nomes ha de sortir root
SELECT grantee, COUNT(*) AS privilegis_globals
FROM information_schema.user_privileges
WHERE privilege_type <> 'USAGE' AND grantee NOT LIKE '\'mysql.%'
GROUP BY grantee;

-- ningu ha de tenir privilegis a nivell de base de dades, ha de sortir 0
SELECT COUNT(*) AS privilegis_a_nivell_de_bd FROM information_schema.schema_privileges
WHERE grantee NOT LIKE '\'mysql.%';

-- ni privilegis destructius sobre taules (drop, delete...), tambe 0
SELECT COUNT(*) AS privilegis_destructius_a_taules
FROM information_schema.table_privileges
WHERE privilege_type IN ('ALL', 'ALL PRIVILEGES', 'DROP', 'ALTER', 'DELETE', 'INSERT')
  AND grantee NOT LIKE '\'mysql.%';

-- els 5 rols son de host % pero estan bloquejats, aixi q cap pot entrar, ha de sortir 0
SELECT COUNT(*) AS comptes_host_obert_actius FROM mysql.user WHERE host = '%' AND account_locked = 'N';

-- i aqui es veu q tots tenen account_locked a Y
SELECT user, host, account_locked FROM mysql.user WHERE host = '%';

-- no hi ha comptes anonims, ha de sortir 0
SELECT COUNT(*) AS comptes_anonims FROM mysql.user WHERE user = '';

-- ni base de dades test, tambe 0
SELECT COUNT(*) AS bases_de_dades_test FROM information_schema.schemata WHERE schema_name = 'test';

-- el limit de connexions per compte, ha de sortir 4
SELECT @@max_user_connections;
