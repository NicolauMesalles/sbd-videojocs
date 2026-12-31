-- m3: vistes per a l'aplicacio de consola i permisos del rol_aplicacio
-- l'app no toca cap taula: nomes aquestes vistes i els dos procediments de m1
-- les vistes son SQL SECURITY DEFINER (root), aixi el compte de l'app nomes necessita permis sobre la vista

USE plataforma_jocs;

-- login i canvi de contrasenya: l'unica vista on hi ha el hash
CREATE VIEW v_app_login AS
SELECT u.id_usuari, u.nom_usuari, u.hash_contrasenya, u.estat, r.nom AS rol
FROM usuaris u
JOIN rols r ON r.id_rol = u.id_rol;

-- registre: amb el WITH CHECK OPTION l'app nomes pot crear jugadors (id_rol 4), mai un administrador
CREATE VIEW v_app_registre AS
SELECT nom_usuari, email, hash_contrasenya, nom, cognoms, data_naixement, id_rol
FROM usuaris
WHERE id_rol = 4
WITH CHECK OPTION;

-- perfil propi: sense nom real, data de naixement ni tutor (R13)
CREATE VIEW v_app_perfil AS
SELECT u.id_usuari, u.nom_usuari, u.email, u.saldo_monedes, u.estat, r.nom AS rol, u.data_registre
FROM usuaris u
JOIN rols r ON r.id_rol = u.id_rol;

CREATE VIEW v_app_cataleg AS
SELECT o.id_objecte, o.nom, o.preu_monedes, j.titol AS joc, j.pegi
FROM objectes o
JOIN jocs j ON j.id_joc = o.id_joc;

CREATE VIEW v_app_compres AS
SELECT c.id_usuari, c.id_compra, o.nom AS objecte, c.preu_pagat, c.data
FROM compres c
JOIN objectes o ON o.id_objecte = c.id_objecte;

-- metodes de pagament sense el titular
CREATE VIEW v_app_metodes AS
SELECT id_metode, id_usuari, tipus, ultims4
FROM metodes_pagament;

-- per enviar missatges (insert) i per llegir els rebuts amb el nom de qui els envia
CREATE VIEW v_app_missatges AS
SELECT id_missatge, contingut, data, id_emissor, id_receptor
FROM missatges;

CREATE VIEW v_app_missatges_rebuts AS
SELECT m.id_receptor, m.data, u.nom_usuari AS emissor, m.contingut
FROM missatges m
JOIN usuaris u ON u.id_usuari = m.id_emissor;

-- permisos del rol de l'app (a m2 ja tenia SELECT a v_perfil_usuaris i EXECUTE dels procediments)
GRANT SELECT, UPDATE (hash_contrasenya) ON v_app_login TO rol_aplicacio;
GRANT INSERT ON v_app_registre TO rol_aplicacio;
GRANT SELECT ON v_app_perfil TO rol_aplicacio;
GRANT SELECT ON v_app_cataleg TO rol_aplicacio;
GRANT SELECT ON v_app_compres TO rol_aplicacio;
GRANT SELECT ON v_app_metodes TO rol_aplicacio;
GRANT INSERT (contingut, id_emissor, id_receptor) ON v_app_missatges TO rol_aplicacio;
GRANT SELECT ON v_app_missatges_rebuts TO rol_aplicacio;
