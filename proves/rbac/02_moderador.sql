-- primer mirem q hem entrat amb el rol de moderador
SELECT USER(), CURRENT_ROLE();

-- aqui nomes ha de veure els missatges denunciats
SELECT COUNT(*) FROM v_missatges_denunciats;
SELECT id_missatge, id_denuncia, motiu, estat FROM v_missatges_denunciats LIMIT 3;

-- resoldre una denuncia es la seva feina, aixo ho ha de poder fer
-- ho fem amb rollback pk quedi com estava
START TRANSACTION;
UPDATE v_moderacio_denuncies SET estat = 'resolta', id_moderador = 3 WHERE id_denuncia = 5;
SELECT id_denuncia, estat, id_moderador FROM v_moderacio_denuncies WHERE id_denuncia = 5;
ROLLBACK;

-- dsp del rollback la denuncia ha de tornar a estar pendent
SELECT id_denuncia, estat, id_moderador FROM v_moderacio_denuncies WHERE id_denuncia = 5;

-- ara les q han de fallar

-- ha de donar error pk el moderador no pot llegir el xat sencer, nomes els missatges denunciats
SELECT * FROM missatges LIMIT 1;

-- ha de donar error pk de la denuncia nomes pot canviar l'estat i el moderador, el motiu no
UPDATE v_moderacio_denuncies SET motiu = 'res' WHERE id_denuncia = 5;

-- ha de donar error pk no ha de saber qui ha fet la denuncia, aquesta columna no surt a la vista
SELECT id_denunciant FROM v_moderacio_denuncies LIMIT 1;

-- ha de donar error pk no es pot fer administrador ell mateix
UPDATE v_perfil_usuaris SET id_rol = 1 WHERE id_usuari = 3;

-- ha de donar error pk tampoc ho pot fer per la vista de gestio, aquesta es nomes de l'administrador
UPDATE v_gestio_usuaris SET id_rol = 1 WHERE id_usuari = 3;

-- ha de donar error pk no pot esborrar denuncies
DELETE FROM v_moderacio_denuncies WHERE id_denuncia = 5;

-- ha de donar error pk el moderador no ha de veure les compres dels jugadors
SELECT * FROM v_compres_jugador;
