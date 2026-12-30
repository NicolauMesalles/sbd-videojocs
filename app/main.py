# m3: aplicacio de consola de la plataforma de jocs
# s'executa amb: docker compose run --rm aplicacio
# l'usuari mai veu un error intern: els errors de mysql i de python van al registre (logs/app.log)

import logging
import os
import sys
from getpass import getpass

from connexio import ErrorApp
import operacions
import seguretat
from seguretat import EntradaNoValida

CARPETA_LOGS = os.environ.get("APP_LOGS", "logs")
os.makedirs(CARPETA_LOGS, exist_ok=True)
logging.basicConfig(
    filename=os.path.join(CARPETA_LOGS, "app.log"),
    level=logging.INFO,
    format="%(asctime)s %(levelname)s %(name)s %(message)s",
)
registre = logging.getLogger("app")


def demanar(text):
    return input(f"{text}: ")


def segur(funcio, *args):
    """Executa una opcio del menu i converteix qualsevol error en un missatge net."""
    try:
        return funcio(*args)
    except EntradaNoValida as e:
        print(f"\n  ✗ {e}")
    except ErrorApp as e:
        print(f"\n  ✗ {e}")
    except Exception:
        # un error que no esperavem: la traça va al registre i l'usuari nomes veu una frase
        registre.exception("error inesperat")
        print("\n  ✗ Hi ha hagut un problema inesperat. Torna-ho a provar.")
    return None


# ---------- sense sessio ----------

def registre_usuari():
    nom_usuari = demanar("Nom d'usuari")  # VULNERABLE: sense validar
    if operacions.usuari_existeix(nom_usuari):
        print("\n  ✗ Aquest nom d'usuari ja està agafat.")
        return
    print("  ✓ El nom està lliure.")
    email = seguretat.validar_email(demanar("Email"))
    nom = seguretat.validar_nom(demanar("Nom"), "nom")
    cognoms = seguretat.validar_nom(demanar("Cognoms"), "cognoms")
    data = seguretat.validar_data_naixement(demanar("Data de naixement (AAAA-MM-DD)"))
    print("  " + seguretat.REQUISITS_CONTRASENYA)
    contrasenya = seguretat.validar_contrasenya_nova(getpass("Contrasenya: "), nom_usuari)
    if getpass("Repeteix la contrasenya: ") != contrasenya:
        print("\n  ✗ Les contrasenyes no coincideixen.")
        return
    operacions.registrar(nom_usuari, email, contrasenya, nom, cognoms, data)
    registre.info("registre nou: %s", nom_usuari)
    print("\n  ✓ Compte creat. Ja pots iniciar sessió.")


def iniciar_sessio():
    nom_usuari = demanar("Nom d'usuari")  # VULNERABLE: sense validar
    contrasenya = getpass("Contrasenya: ")
    usuari = operacions.iniciar_sessio(nom_usuari, contrasenya)
    if usuari is None:
        registre.warning("login fallit: %s", nom_usuari)
        print("\n  ✗ Usuari o contrasenya incorrectes.")
        return None
    registre.info("login correcte: %s", nom_usuari)
    print(f"\n  ✓ Hola, {usuari['nom_usuari']} ({usuari['rol']}).")
    return usuari


def cercar():
    text = demanar("Què busques")  # VULNERABLE: sense validar
    files = operacions.cercar_objectes(text)
    if not files:
        print("\n  Cap objecte coincideix.")
        return
    print(f"\n  {'id':>4}  {'objecte':<30} {'preu':>6}  joc")
    for id_objecte, nom, preu, joc in files:
        print(f"  {id_objecte:>4}  {nom:<30} {preu:>6}  {joc}")


# ---------- amb sessio ----------

def veure_perfil(usuari):
    p = operacions.perfil(usuari["id_usuari"])
    print(f"\n  Usuari:   {p['nom_usuari']}")
    print(f"  Email:    {p['email']}")
    print(f"  Rol:      {p['rol']}")
    print(f"  Estat:    {p['estat']}")
    print(f"  Saldo:    {p['saldo_monedes']} monedes")
    print(f"  Registre: {p['data_registre']:%d/%m/%Y}")


def comprar(usuari):
    id_objecte = seguretat.validar_enter(demanar("Id de l'objecte"), "L'id de l'objecte")
    id_compra, preu, saldo = operacions.comprar(usuari["id_usuari"], id_objecte)
    print(f"\n  ✓ Compra {id_compra} feta per {preu} monedes. Et queden {saldo}.")


def recarregar(usuari):
    llista = operacions.metodes(usuari["id_usuari"])
    if not llista:
        print("\n  ✗ No tens cap mètode de pagament.")
        return
    for id_metode, tipus, ultims4 in llista:
        print(f"  {id_metode:>4}  {tipus}" + (f" acabada en {ultims4}" if ultims4 else ""))
    id_metode = seguretat.validar_enter(demanar("Id del mètode"), "L'id del mètode")
    import_eur = seguretat.validar_import(demanar("Import (5, 10, 20 o 50 €)"))
    _, monedes, saldo = operacions.recarregar(usuari["id_usuari"], id_metode, import_eur)
    print(f"\n  ✓ Has rebut {monedes} monedes. Saldo: {saldo}.")


def les_meves_compres(usuari):
    files = operacions.compres(usuari["id_usuari"])
    if not files:
        print("\n  Encara no has comprat res.")
        return
    for id_compra, objecte, preu, data in files:
        print(f"  {data:%d/%m/%Y}  {objecte:<30} {preu:>6} monedes  (compra {id_compra})")


def enviar_missatge(usuari):
    receptor = seguretat.validar_usuari(demanar("Per a qui (nom d'usuari)"))
    text = seguretat.validar_missatge(demanar("Missatge"))
    operacions.enviar_missatge(usuari["id_usuari"], receptor, text)
    print("\n  ✓ Missatge enviat.")


def missatges_rebuts(usuari):
    files = operacions.missatges_rebuts(usuari["id_usuari"])
    if not files:
        print("\n  No tens missatges.")
        return
    for data, emissor, contingut in files:
        print(f"  {data:%d/%m %H:%M}  {emissor}: {contingut}")


def canviar_contrasenya(usuari):
    actual = getpass("Contrasenya actual: ")
    print("  " + seguretat.REQUISITS_CONTRASENYA)
    nova = seguretat.validar_contrasenya_nova(getpass("Contrasenya nova: "), usuari["nom_usuari"])
    if getpass("Repeteix la nova: ") != nova:
        print("\n  ✗ Les contrasenyes no coincideixen.")
        return
    operacions.canviar_contrasenya(usuari["id_usuari"], actual, nova)
    registre.info("canvi de contrasenya: %s", usuari["nom_usuari"])
    print("\n  ✓ Contrasenya canviada.")


MENU_SESSIO = [
    ("Veure el meu perfil i saldo", veure_perfil),
    ("Cercar objectes", lambda u: cercar()),
    ("Comprar un objecte", comprar),
    ("Recarregar monedes", recarregar),
    ("Les meves compres", les_meves_compres),
    ("Enviar un missatge", enviar_missatge),
    ("Missatges rebuts", missatges_rebuts),
    ("Canviar la contrasenya", canviar_contrasenya),
]


def menu_sessio(usuari):
    while True:
        print(f"\n=== {usuari['nom_usuari']} ===")
        for i, (text, _) in enumerate(MENU_SESSIO, 1):
            print(f"  {i}. {text}")
        print("  0. Tancar la sessió")
        opcio = demanar("Opció").strip()
        if opcio == "0":
            return
        if opcio.isdigit() and 1 <= int(opcio) <= len(MENU_SESSIO):
            segur(MENU_SESSIO[int(opcio) - 1][1], usuari)
        else:
            print("  Opció no vàlida.")


def main():
    print("Plataforma de videojocs · SBD Grup 4 · BRANCA VULNERABLE (només per a les proves de SQLi)")
    while True:
        print("\n  1. Iniciar sessió\n  2. Registrar-me\n  3. Cercar objectes\n  0. Sortir")
        opcio = demanar("Opció").strip()
        if opcio == "1":
            usuari = segur(iniciar_sessio)
            if usuari:
                menu_sessio(usuari)
        elif opcio == "2":
            segur(registre_usuari)
        elif opcio == "3":
            segur(cercar)
        elif opcio == "0":
            return
        else:
            print("  Opció no vàlida.")


if __name__ == "__main__":
    try:
        main()
    except (KeyboardInterrupt, EOFError):
        print("\nFins aviat.")
        sys.exit(0)
