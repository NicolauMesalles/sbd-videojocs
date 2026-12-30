# m3: totes les consultes de l'app
# !!! BRANCA VULNERABLE: usuari_existeix, iniciar_sessio i cercar_objectes enganxen el text de l'usuari
# !!! dins de la sentencia (f-string). no es pot fusionar mai a development ni a main
# l'app nomes toca les vistes v_app_* i els procediments de m1 (16_vistes_app.sql)

from connexio import ErrorApp, connexio
import seguretat


def usuari_existeix(nom_usuari):
    with connexio() as con:
        cur = con.cursor()
        # VULNERABLE: cega booleana (la resposta es lliure/agafat)
        cur.execute(f"SELECT COUNT(*) FROM v_app_login WHERE nom_usuari = '{nom_usuari}'")
        (total,) = cur.fetchone()
        return total > 0


def iniciar_sessio(nom_usuari, contrasenya):
    """Torna l'usuari si el nom i la contrasenya son bons, o None. Mai diu quin dels dos ha fallat."""
    with connexio() as con:
        cur = con.cursor(dictionary=True)
        # VULNERABLE: in-band amb UNION (entrar sense contrasenya) i cega basada en temps
        cur.execute(
            "SELECT id_usuari, nom_usuari, hash_contrasenya, estat, rol "
            f"FROM v_app_login WHERE nom_usuari = '{nom_usuari}'"
        )
        fila = cur.fetchone()

    if fila is None:
        seguretat.comprovar(contrasenya, seguretat.HASH_FALS)
        return None
    if not seguretat.comprovar(contrasenya, fila["hash_contrasenya"]):
        return None
    if fila["estat"] != "actiu":
        raise ErrorApp("Aquest compte està suspès o expulsat.")
    del fila["hash_contrasenya"]
    return fila


def registrar(nom_usuari, email, contrasenya, nom, cognoms, data_naixement):
    hash_nou = seguretat.fer_hash(contrasenya)
    with connexio() as con:
        cur = con.cursor()
        # la vista nomes deixa inserir jugadors (WITH CHECK OPTION sobre id_rol = 4)
        cur.execute(
            "INSERT INTO v_app_registre (nom_usuari, email, hash_contrasenya, nom, cognoms, data_naixement, id_rol) "
            "VALUES (%s, %s, %s, %s, %s, %s, 4)",
            (nom_usuari, email, hash_nou, nom, cognoms, data_naixement),
        )


def perfil(id_usuari):
    with connexio() as con:
        cur = con.cursor(dictionary=True)
        cur.execute(
            "SELECT nom_usuari, email, saldo_monedes, estat, rol, data_registre "
            "FROM v_app_perfil WHERE id_usuari = %s",
            (id_usuari,),
        )
        return cur.fetchone()


def cercar_objectes(text):
    with connexio() as con:
        cur = con.cursor()
        # VULNERABLE: in-band amb UNION (el resultat de l'atacant surt per pantalla)
        cur.execute(
            "SELECT id_objecte, nom, preu_monedes, joc FROM v_app_cataleg "
            f"WHERE nom LIKE '%{text}%' ORDER BY preu_monedes LIMIT 20"
        )
        return cur.fetchall()


def comprar(id_usuari, id_objecte):
    with connexio() as con:
        cur = con.cursor()
        # comprar_objecte (m1) ja fa la transaccio, el bloqueig de la fila i el rollback
        cur.callproc("comprar_objecte", (id_usuari, id_objecte))
        for resultat in cur.stored_results():
            return resultat.fetchone()  # (id_compra, preu_pagat, saldo_restant)


def metodes(id_usuari):
    with connexio() as con:
        cur = con.cursor()
        cur.execute(
            "SELECT id_metode, tipus, ultims4 FROM v_app_metodes WHERE id_usuari = %s ORDER BY id_metode",
            (id_usuari,),
        )
        return cur.fetchall()


def recarregar(id_usuari, id_metode, import_eur):
    # el metode ha de ser de l'usuari: ho comprova el procediment, pero ho mirem abans per donar un missatge clar
    if id_metode not in [m[0] for m in metodes(id_usuari)]:
        raise ErrorApp("Aquest mètode de pagament no és teu.")
    with connexio() as con:
        cur = con.cursor()
        cur.callproc("recarregar_monedes", (id_usuari, id_metode, import_eur))
        for resultat in cur.stored_results():
            return resultat.fetchone()


def compres(id_usuari):
    with connexio() as con:
        cur = con.cursor()
        cur.execute(
            "SELECT id_compra, objecte, preu_pagat, data FROM v_app_compres "
            "WHERE id_usuari = %s ORDER BY data DESC LIMIT 20",
            (id_usuari,),
        )
        return cur.fetchall()


def enviar_missatge(id_emissor, nom_receptor, text):
    with connexio() as con:
        cur = con.cursor()
        cur.execute("SELECT id_usuari FROM v_perfil_usuaris WHERE nom_usuari = %s AND estat = 'actiu'", (nom_receptor,))
        fila = cur.fetchone()
        if fila is None:
            raise ErrorApp("No hi ha cap usuari actiu amb aquest nom.")
        if fila[0] == id_emissor:
            raise ErrorApp("No et pots enviar missatges a tu mateix.")
        cur.execute(
            "INSERT INTO v_app_missatges (contingut, id_emissor, id_receptor) VALUES (%s, %s, %s)",
            (text, id_emissor, fila[0]),
        )


def missatges_rebuts(id_usuari):
    with connexio() as con:
        cur = con.cursor()
        cur.execute(
            "SELECT data, emissor, contingut FROM v_app_missatges_rebuts "
            "WHERE id_receptor = %s ORDER BY data DESC LIMIT 10",
            (id_usuari,),
        )
        return cur.fetchall()


def canviar_contrasenya(id_usuari, actual, nova):
    with connexio() as con:
        cur = con.cursor()
        cur.execute("SELECT hash_contrasenya FROM v_app_login WHERE id_usuari = %s", (id_usuari,))
        fila = cur.fetchone()
        if fila is None or not seguretat.comprovar(actual, fila[0]):
            raise ErrorApp("La contrasenya actual no és correcta.")
        cur.execute(
            "UPDATE v_app_login SET hash_contrasenya = %s WHERE id_usuari = %s",
            (seguretat.fer_hash(nova), id_usuari),
        )
