-- primer mirem q hem entrat amb el rol d'auditor
SELECT USER(), CURRENT_ROLE();

-- l'auditor nomes llegeix, aqui ha de poder veure les tres vistes q li toquen
SELECT * FROM v_perfil_usuaris LIMIT 3;
SELECT * FROM v_tutors LIMIT 3;
SELECT COUNT(*) FROM v_moderacio_denuncies;

-- ara les q han de fallar, pk l'auditor no pot modificar res

-- ha de donar error pk no pot resoldre denuncies
UPDATE v_moderacio_denuncies SET estat = 'resolta' WHERE id_denuncia = 5;

-- ha de donar error pk no pot expulsar usuaris
UPDATE v_perfil_usuaris SET estat = 'expulsat' WHERE id_usuari = 15;

-- ha de donar error pk no pot esborrar denuncies
DELETE FROM v_moderacio_denuncies WHERE id_denuncia = 5;

-- ha de donar error pk no pot comprar ni mou monedes
CALL comprar_objecte(15, 3);

-- ha de donar error pk tampoc pot recarregar monedes
CALL recarregar_monedes(15, 3, 1.00);

-- ha de donar error pk no pot llegir els missatges denunciats
SELECT * FROM v_missatges_denunciats LIMIT 1;

-- ha de donar error pk tampoc el xat complet
SELECT * FROM missatges LIMIT 1;

-- ha de donar error pk no ha de veure les compres
SELECT * FROM compres LIMIT 1;

-- ha de donar error pk no ha de veure les dades de pagament
SELECT * FROM metodes_pagament LIMIT 1;
