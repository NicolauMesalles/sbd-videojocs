# m3: connexio a mysql amb el compte de l'app (app_jocs)
# les credencials surten de l'entorn (.env), mai del codi
# qualsevol error de mysql es guarda al registre i cap amunt nomes puja un ErrorApp amb un missatge net

import logging
import os
from contextlib import contextmanager

import mysql.connector

registre = logging.getLogger("app")


class ErrorApp(Exception):
    """Error que es pot ensenyar a l'usuari: no porta res intern de mysql."""


def _config():
    try:
        return {
            "host": os.environ["DB_HOST"],
            "port": int(os.environ.get("DB_PORT", "3306")),
            "database": os.environ["MYSQL_DATABASE"],
            "user": os.environ["APP_DB_USER"],
            "password": os.environ["APP_DB_PASSWORD"],
        }
    except KeyError as e:
        # no diem quin valor te, nomes quina variable falta
        registre.error("falta la variable d'entorn %s", e)
        raise ErrorApp("L'aplicació no està ben configurada. Revisa el fitxer .env.") from None


@contextmanager
def connexio():
    """Obre una connexio xifrada (tls), la tanca sempre i tradueix els errors de mysql."""
    cfg = _config()
    con = None
    try:
        # require_secure_transport esta a ON (m2, CIS 8.1): sense tls mysql ens tanca la porta
        con = mysql.connector.connect(**cfg, ssl_disabled=False, connection_timeout=10)
        yield con
        con.commit()
    except mysql.connector.Error as e:
        if con is not None and con.is_connected():
            con.rollback()
        # al registre hi va tot (codi i missatge de mysql), a l'usuari res d'intern
        registre.error("error de mysql %s: %s", e.errno, e.msg)
        raise ErrorApp(missatge_per_usuari(e)) from None
    finally:
        if con is not None and con.is_connected():
            con.close()


def missatge_per_usuari(e):
    """Passa un error de mysql a una frase que no explica res de la base de dades."""
    # 45000 son els SIGNAL dels procediments de m1 (saldo, compte suspes...): ja son frases per a l'usuari
    if getattr(e, "sqlstate", None) == "45000":
        return e.msg
    if e.errno == 3819:  # check: saldo negatiu
        return "No tens prou monedes per fer aquesta compra."
    if e.errno == 1062:  # unique: nom d'usuari o email repetit
        return "Aquest nom d'usuari o aquest email ja estan agafats."
    if e.errno == 1644:  # signal del trigger de menors
        return "Els menors de 14 anys s'han de registrar amb un tutor."
    if e.errno in (2003, 2005, 2013, 2055):
        return "No s'ha pogut connectar amb el servidor. Torna-ho a provar d'aquí a una estona."
    return "No s'ha pogut completar l'operació. Torna-ho a provar."
