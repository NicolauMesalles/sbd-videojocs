-- primer mirem q hem entrat amb el rol de jugador
SELECT USER(), CURRENT_ROLE();

-- aqui nomes ha de veure les seves compres
SELECT COUNT(*) FROM v_compres_jugador;
SELECT * FROM v_compres_jugador LIMIT 3;

-- amb els dos procediments de m1 si q pot operar, recarregar monedes i comprar
-- ull q fan commit dins, aixo no es pot desfer amb rollback, dsp s'ha d'executar 99_restaurar.sql amb root
CALL recarregar_monedes(13, 1, 10.00);
CALL comprar_objecte(13, 2);

-- ara les q han de fallar

-- ha de donar error pk no pot llegir la taula de compres directament, nomes la seva vista
SELECT * FROM compres LIMIT 1;

-- ha de donar error pk tampoc la de recarregues
SELECT * FROM recarregues LIMIT 1;

-- ha de donar error pk no es pot posar saldo ell mateix
UPDATE usuaris SET saldo_monedes = 999999 WHERE id_usuari = 13;

-- ha de donar error pk tampoc pot canviar el preu d'una compra per la vista
UPDATE v_compres_jugador SET preu_pagat = 1;

-- ha de donar error pk no es pot fer administrador
UPDATE usuaris SET id_rol = 1 WHERE id_usuari = 13;

-- ha de donar error pk no ha de veure els altres usuaris
SELECT * FROM v_perfil_usuaris LIMIT 1;

-- ha de donar error pk no ha de veure el xat
SELECT * FROM v_missatges_denunciats LIMIT 1;

-- ha de donar error pk no pot esborrar taules
DROP TABLE compres;

-- ha de donar error pk no pot canviar l'esquema
ALTER TABLE usuaris ADD COLUMN intrus INT;

-- aqui lo important, ha de donar error pk un jugador no pot gastar les monedes d'un altre (el 15)
-- el procediment ho para amb un missatge q diu q nomes pot operar amb el seu propi compte
-- sense la correccio de 13_transaccions.sql aixo passaria pk el permis d'executar no mira els parametres
CALL comprar_objecte(15, 3);

-- ha de donar error pk tampoc pot posar monedes al compte d'un altre
CALL recarregar_monedes(15, 3, 10.00);
