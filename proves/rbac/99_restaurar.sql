-- aixo es amb root i va dsp de 04_jugador_13.sql, deixa les dades com estaven
-- a m0 hi ha 1500 compres i 800 recarregues, tot el q te id mes gran ve de les proves
DELETE FROM compres WHERE id_compra > 1500;
DELETE FROM recarregues WHERE id_recarrega > 800;
UPDATE usuaris SET saldo_monedes = 950 WHERE id_usuari = 13;
UPDATE usuaris SET saldo_monedes = 100 WHERE id_usuari = 15;

-- comprovem q el 13 torna a tenir 950 monedes i 4 compres, i el 15 100 monedes i 3 compres
SELECT u.id_usuari, u.saldo_monedes, (SELECT COUNT(*) FROM compres c WHERE c.id_usuari = u.id_usuari) AS compres
FROM usuaris u WHERE u.id_usuari IN (13, 15);

-- el control de saldos de m1, ha de sortir 0
SELECT COUNT(*) AS saldos_que_no_quadren
FROM usuaris u
WHERE u.saldo_monedes <>
  (SELECT COALESCE(SUM(monedes), 0) FROM recarregues r WHERE r.id_usuari = u.id_usuari)
  - (SELECT COALESCE(SUM(preu_pagat), 0) FROM compres c WHERE c.id_usuari = u.id_usuari);
