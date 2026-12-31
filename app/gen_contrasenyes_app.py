# m3: dona contrasenya d'aplicacio (bcrypt) als 5 usuaris de prova, perque es pugui entrar a l'app
# la contrasenya es PROVES_PASSWORD del .env, la mateixa dels comptes de mysql de m1 i m2
# el fitxer que genera NO es puja al git (.gitignore): porta hashos d'una contrasenya del .env
# i, com que la sal es aleatoria, canvia a cada arrencada
# la resta d'usuaris es queden amb el valor aleatori de faker i no poden entrar (no es bcrypt)

import os
import sys

import bcrypt

USUARIS_PROVA = ["santanaelena", "renatobartolome", "ojedajuan-jose", "jordiarranz", "hroura"]

contrasenya = os.environ.get("PROVES_PASSWORD")
if not contrasenya:
    print("Falta PROVES_PASSWORD al .env")
    sys.exit(1)

linies = ["USE plataforma_jocs;"]
for nom in USUARIS_PROVA:
    h = bcrypt.hashpw(contrasenya.encode("utf-8"), bcrypt.gensalt(12)).decode("ascii")
    linies.append(f"UPDATE usuaris SET hash_contrasenya = '{h}' WHERE nom_usuari = '{nom}';")

with open("db/18_contrasenyes_app.sql", "w", encoding="utf-8") as f:
    f.write("\n".join(linies) + "\n")
