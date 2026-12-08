-- primer mirem q hem entrat amb el rol d'administrador
SELECT USER(), CURRENT_ROLE();

-- aqui ha de veure els usuaris pero sense email ni data de naixement
SELECT * FROM v_gestio_usuaris LIMIT 3;

-- ara suspenem un jugador i li canviem el rol, aixo si q ho ha de poder fer
-- ho fem amb rollback pk dsp no quedi res canviat
START TRANSACTION;
UPDATE v_gestio_usuaris SET estat = 'suspes' WHERE id_usuari = 15;
UPDATE v_gestio_usuaris SET id_rol = 2 WHERE id_usuari = 15;
SELECT id_usuari, id_rol, estat FROM v_gestio_usuaris WHERE id_usuari = 15;
ROLLBACK;

-- dsp del rollback ha de tornar a estar com abans
SELECT id_usuari, id_rol, estat FROM v_gestio_usuaris WHERE id_usuari = 15;

-- tambe ha de poder mirar els tutors i les denuncies
SELECT * FROM v_tutors LIMIT 3;
SELECT COUNT(*) FROM v_moderacio_denuncies;

-- ara les q han de fallar

-- ha de donar error pk l'administrador nomes pot canviar el rol i l'estat, el nom d'usuari no
UPDATE v_gestio_usuaris SET nom_usuari = 'intrus' WHERE id_usuari = 15;

-- ha de donar error pk la data de naixement no surt a la vista
SELECT data_naixement FROM v_gestio_usuaris LIMIT 1;

-- ha de donar error pk tampoc la pot canviar directament a la taula d'usuaris
UPDATE usuaris SET data_naixement = '1990-01-01' WHERE id_usuari = 450;

-- ha de donar error pk no pot llegir la taula d'usuaris directament, nomes les vistes
SELECT * FROM usuaris LIMIT 1;

-- ha de donar error pk no pot esborrar usuaris
DELETE FROM v_gestio_usuaris WHERE id_usuari = 15;

-- ha de donar error pk l'administrador no pot comprar ni tocar monedes
CALL comprar_objecte(1, 3);

-- ha de donar error pk no pot esborrar taules
DROP TABLE compres;

-- ha de donar error pk no pot crear taules
CREATE TABLE intrus (id INT);

-- ha de donar error pk crear comptes de mysql nomes ho pot fer root
CREATE USER 'intrus'@'localhost' IDENTIFIED BY 'x';
