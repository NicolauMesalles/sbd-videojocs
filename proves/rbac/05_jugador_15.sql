-- primer mirem q hem entrat amb el rol de jugador
SELECT USER(), CURRENT_ROLE();

-- ha de veure la mateixa vista q el 13 pero amb les seves compres, cap de les de jordiarranz
SELECT COUNT(*) FROM v_compres_jugador;
SELECT * FROM v_compres_jugador;

-- ara les q han de fallar

-- ha de donar error pk no pot veure les compres del 13 saltant-se la vista
SELECT * FROM compres WHERE id_usuari = 13;

-- ha de donar error pk no pot gastar les monedes del 13, nomes les seves
CALL comprar_objecte(13, 3);
