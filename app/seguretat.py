# m3: contrasenyes amb bcrypt i validacio de tot el que escriu l'usuari
# la validacio es una segona barrera: la primera son les consultes parametritzades d'operacions.py

import re
from datetime import date

import bcrypt

# cost 12: uns 0,2-0,3 s per hash. prou lent per frenar un atac de diccionari offline
# i prou rapid perque l'usuari no noti res en entrar
COST_BCRYPT = 12

PATRO_USUARI = re.compile(r"^[a-z0-9._-]{3,30}$")
PATRO_EMAIL = re.compile(r"^[A-Za-z0-9._%+-]{1,64}@[A-Za-z0-9.-]{1,63}\.[A-Za-z]{2,10}$")
PATRO_NOM = re.compile(r"^[A-Za-zÀ-ÿ' -]{1,50}$")
# per cercar objectes: lletres, numeros, espais, guio i apostrof. res de parentesis, comes, punts i comes ni comentaris
PATRO_CERCA = re.compile(r"^[\wÀ-ÿ' -]{1,40}$")
PATRO_MISSATGE = re.compile(r"^[^\x00-\x1f]{1,500}$")

IMPORTS_PERMESOS = (5, 10, 20, 50)


class EntradaNoValida(ValueError):
    """L'usuari ha escrit alguna cosa que no compleix el format."""


def fer_hash(contrasenya):
    """bcrypt genera una sal aleatoria per a cada hash i la guarda dins del mateix hash ($2b$12$<sal><hash>)."""
    return bcrypt.hashpw(contrasenya.encode("utf-8"), bcrypt.gensalt(COST_BCRYPT)).decode("ascii")


def comprovar(contrasenya, hash_guardat):
    """Compara en temps constant. Un hash que no sigui bcrypt (les dades de faker) mai coincideix."""
    if not hash_guardat or not hash_guardat.startswith("$2"):
        return False
    try:
        return bcrypt.checkpw(contrasenya.encode("utf-8"), hash_guardat.encode("ascii"))
    except ValueError:
        return False


# hash d'una contrasenya que no existeix: quan l'usuari no hi es fem igualment un checkpw
# perque el temps de resposta no digui si el nom d'usuari existeix
HASH_FALS = fer_hash("aquesta-contrasenya-no-la-te-ningu")


def validar_usuari(nom):
    nom = nom.strip().lower()
    if not PATRO_USUARI.fullmatch(nom):
        raise EntradaNoValida("El nom d'usuari ha de tenir de 3 a 30 caràcters: lletres minúscules, números, punt, guió o guió baix.")
    return nom


# es mostra abans de demanar una contrasenya nova. ha de coincidir amb validar_contrasenya_nova
REQUISITS_CONTRASENYA = (
    "La contrasenya ha de tenir entre 12 i 72 caràcters, una minúscula, "
    "una majúscula i un número, i no pot contenir el nom d'usuari."
)


def validar_contrasenya_nova(contrasenya, nom_usuari):
    errors = []
    if len(contrasenya) < 12:
        errors.append("com a mínim 12 caràcters")
    if len(contrasenya) > 72:
        # bcrypt nomes mira els 72 primers bytes
        errors.append("com a màxim 72 caràcters")
    if not re.search(r"[a-z]", contrasenya):
        errors.append("una minúscula")
    if not re.search(r"[A-Z]", contrasenya):
        errors.append("una majúscula")
    if not re.search(r"\d", contrasenya):
        errors.append("un número")
    if nom_usuari and nom_usuari.lower() in contrasenya.lower():
        errors.append("no pot contenir el nom d'usuari")
    if errors:
        raise EntradaNoValida("La contrasenya ha de tenir: " + ", ".join(errors) + ".")
    return contrasenya


def validar_email(email):
    email = email.strip()
    if len(email) > 100 or not PATRO_EMAIL.fullmatch(email):
        raise EntradaNoValida("L'email no té un format vàlid.")
    return email


def validar_nom(text, camp):
    text = text.strip()
    if not PATRO_NOM.fullmatch(text):
        raise EntradaNoValida(f"El camp {camp} només pot tenir lletres, espais, guions i apòstrofs (màxim 50).")
    return text


def validar_data_naixement(text):
    try:
        data = date.fromisoformat(text.strip())
    except ValueError:
        raise EntradaNoValida("La data ha de tenir el format AAAA-MM-DD.") from None
    avui = date.today()
    edat = avui.year - data.year - ((avui.month, avui.day) < (data.month, data.day))
    if edat < 14:
        raise EntradaNoValida("Els menors de 14 anys no es poden registrar sols: cal el consentiment d'un tutor (LOPDGDD, art. 7).")
    if edat > 120:
        raise EntradaNoValida("La data de naixement no és correcta.")
    return data


def validar_cerca(text):
    text = text.strip()
    if not PATRO_CERCA.fullmatch(text):
        raise EntradaNoValida("La cerca només pot tenir lletres, números, espais, guions i apòstrofs (màxim 40).")
    return text


def validar_enter(text, camp, minim=1, maxim=10_000_000):
    try:
        valor = int(text.strip())
    except ValueError:
        raise EntradaNoValida(f"{camp} ha de ser un número.") from None
    if not minim <= valor <= maxim:
        raise EntradaNoValida(f"{camp} ha d'estar entre {minim} i {maxim}.")
    return valor


def validar_import(text):
    valor = validar_enter(text, "L'import", 1, 50)
    if valor not in IMPORTS_PERMESOS:
        raise EntradaNoValida("Només es pot recarregar 5, 10, 20 o 50 €.")
    return valor


def validar_missatge(text):
    text = text.strip()
    if not PATRO_MISSATGE.fullmatch(text):
        raise EntradaNoValida("El missatge ha de tenir d'1 a 500 caràcters.")
    return text
