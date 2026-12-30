# Plataforma de videojocs online

Projecte de SBD (cas 4): base de dades MySQL per a una plataforma de videojocs on els usuaris compren monedes, gasten les monedes en objectes dels jocs, xategen entre ells i poden denunciar missatges.

## Model entitat-relació

![Model E-R](docs/model_er.png)

## Estructura del projecte

```
.
├── app/              aplicació de consola (M3) i scripts Python que generen les dades de prova
├── db/               scripts SQL que MySQL executa en ordre en arrencar
├── docs/             documentació (diagrama E-R, informes de fita i evidències)
├── proves/           guions de les proves de M1 i M2, per executar a mà pas a pas
├── backup/           còpies de seguretat
├── config/           configuració de MySQL i diccionari de contrasenyes
├── compose.yml       serveis de Docker
├── .env.example      plantilla de variables d'entorn
└── requirements.txt  dependències de Python
```

## Posada en marxa

Cal tenir Docker amb Docker Compose.

1. Copiar la plantilla de variables i canviar les contrasenyes:

   ```bash
   cp .env.example .env
   ```

   `APP_DB_PASSWORD` és la contrasenya del compte de MySQL de l'aplicació i `XIFRAT_CLAU` la frase d'on surt la clau de les columnes xifrades (M3). Totes dues han de complir la mateixa política que `PROVES_PASSWORD` i no poden tenir cometes simples.

   `PROVES_PASSWORD` és la contrasenya dels cinc comptes de prova. Ha de complir la política de contrasenyes: com a mínim 15 caràcters, amb una majúscula, una minúscula, un número i un símbol, sense cap paraula del diccionari i sense cometes simples. Si falta o no compleix, els comptes no es creen i MySQL no acaba d'arrencar.

2. Arrencar-ho tot:

   ```bash
   docker compose up -d
   ```

   Primer arrenca el contenidor `app`, que instal·la Faker, executa els scripts de Python i escriu els `.sql` a `db/`. Quan acaba, arrenca MySQL, que la primera vegada executa tots els fitxers de `db/` per ordre numèric: primer crea l'esquema i després hi carrega les dades. Pot trigar una mica.

   Es pot seguir el procés amb `docker compose logs -f`.

3. Connectar-s'hi:

   ```bash
   docker exec -it BBDD_Videojocs mysql -u root -p plataforma_jocs
   ```

   El port 3306 només s'obre a `127.0.0.1`, així que també s'hi pot connectar un client local (DBeaver, Workbench…).

Els scripts de `db/` només s'executen quan el volum és buit. Per tornar a carregar-ho tot des de zero:

```bash
docker compose down -v
docker compose up -d
```

## Esquema

L'esquema és a `db/01_schema.sql`. Taules:

| Taula | Què guarda |
|---|---|
| `rols` | administrador, moderador, auditor i jugador |
| `tutors` | pares o tutors dels usuaris menors de 14 anys |
| `usuaris` | comptes de la plataforma, amb rol, saldo de monedes i tutor si cal |
| `jocs` | títol, gènere i PEGI |
| `objectes` | articles que es poden comprar dins de cada joc |
| `metodes_pagament` | targeta, PayPal o Bizum (de la targeta només els 4 últims dígits) |
| `recarregues` | pagaments en euros que es converteixen en monedes |
| `compres` | objectes comprats amb monedes, amb el preu que es va pagar |
| `missatges` | xat entre usuaris |
| `denuncies` | denúncies de missatges i el moderador que les resol |

Dos triggers (`comprovar_tutor_insert` i `comprovar_tutor_update`) impedeixen que un usuari menor de 14 anys es quedi sense tutor. No es pot fer amb un `CHECK` perquè MySQL no hi deixa fer servir `CURDATE()`.

## Dades de prova

Les dades es generen amb [Faker](https://faker.readthedocs.io/) en castellà (`es_ES`). Els scripts de `app/` no es connecten a MySQL: cadascun escriu un fitxer `.sql` a `db/` i és MySQL qui el carrega en arrencar.

```
app/gen_*.py  ──escriuen──▶  db/*.sql  ──es munta a──▶  MySQL els executa  ──▶  taules plenes
```

Cada script té una llavor fixa, així que tothom obté exactament les mateixes dades si fa servir la mateixa versió de Faker (la de `requirements.txt`) i la mateixa zona horària (UTC), perquè Faker calcula algunes dates a partir de l'hora local. Per això els `.sql` generats també són al repositori: el contenidor `app` els torna a escriure iguals.

| Fitxer SQL | Script | Files | Detalls |
|---|---|---|---|
| `02_tutors.sql` | `generar_dades.py` | 40 | DNI amb lletra correcta |
| `03_usuaris.sql` | `gen_usuaris.py` | 500 | vegeu la taula de rangs d'id |
| `04_jocs.sql` | `gen_jocs.py` | 20 | el PEGI depèn del gènere |
| `05_objectes.sql` | `gen_objectes.py` | 100 | 5 per joc |
| `06_metodes_pagament.sql` | `gen_metodes.py` | 400 | un per jugador adult |
| `07_recarregues.sql` | `gen_recarregues.py` | 800 | 1 € = 100 monedes |
| `08_compres.sql` | `gen_compres.py` | 1500 | només si l'usuari té prou saldo |
| `09_missatges.sql` | `gen_missatges.py` | 3000 | ningú s'envia missatges a si mateix |
| `10_denuncies.sql` | `gen_denuncies.py` | 200 | les fa el receptor del missatge; el 70 % estan resoltes |
| `11_saldos.sql` | — | — | calcula `saldo_monedes` (recàrregues − compres) |

Rangs d'id dels usuaris:

| Ids | Rol | Observacions |
|---|---|---|
| 1–2 | administrador | |
| 3–10 | moderador | resolen les denúncies |
| 11–12 | auditor | |
| 13–440 | jugador | 13–412 tenen mètode de pagament, recàrregues i compres |
| 441–500 | jugador | menors de 14 anys, amb tutor |

### Comprovar que funciona

Després d'arrencar des de zero, les taules han de tenir les files de la taula anterior:

```bash
docker exec -it BBDD_Videojocs mysql -u root -p plataforma_jocs \
  -e "SELECT COUNT(*) FROM usuaris; SELECT COUNT(*) FROM compres; SELECT COUNT(*) FROM missatges;"
```

Ha de sortir 500, 1500 i 3000. I `git diff db/` no ha de mostrar cap canvi, perquè els scripts generen exactament el que hi ha al repositori.

### Generar les dades sense Docker

El contenidor `app` ja ho fa sol, però també es poden executar els scripts en local, des de l'arrel del projecte:

```bash
python -m venv .venv
source .venv/bin/activate
pip install -r requirements.txt

export TZ=UTC
python app/generar_dades.py
python app/gen_usuaris.py
python app/gen_jocs.py
python app/gen_objectes.py
python app/gen_metodes.py
python app/gen_recarregues.py
python app/gen_compres.py
python app/gen_missatges.py
python app/gen_denuncies.py
```

Després cal recrear el volum (`docker compose down -v`) perquè MySQL torni a carregar les dades.

## Vistes i comptes de prova (M1)

`db/12_vistes.sql` crea quatre vistes. Dues amaguen columnes i dues filtren files:

| Vista | Què deixa veure |
|---|---|
| `v_perfil_usuaris` | usuaris sense email, hash, nom, cognoms, data de naixement ni saldo |
| `v_tutors` | tutors sense DNI, email ni telèfon |
| `v_compres_jugador` | només les compres del jugador que ha obert la sessió |
| `v_missatges_denunciats` | només els missatges que tenen una denúncia |

`db/14_comptes_prova.sh` crea quatre comptes de MySQL que només tenen `SELECT` sobre les vistes, no sobre les taules. El nom de cada compte és el `nom_usuari` d'un usuari de les dades de prova i la contrasenya és `PROVES_PASSWORD` del `.env`:

| Compte | Usuari | Vistes que pot consultar |
|---|---|---|
| `jordiarranz` | jugador, id 13 | `v_compres_jugador` |
| `hroura` | jugador, id 15 | `v_compres_jugador` |
| `renatobartolome` | moderador, id 3 | `v_perfil_usuaris`, `v_missatges_denunciats` |
| `ojedajuan-jose` | auditor, id 11 | `v_perfil_usuaris`, `v_tutors` |

A M2 els comptes passen a `localhost`, se n'hi afegeix un cinquè (`santanaelena`, administrador, id 1) i els permisos ja no es donen directament al compte: els reben pel rol (vegeu [Matriu RBAC (M2)](#matriu-rbac-m2)).

Per entrar amb un d'aquests comptes:

```bash
docker exec -it BBDD_Videojocs mysql -u jordiarranz -p plataforma_jocs
```

Les proves són a `proves/vistes/proves_vistes.sql`: cada bloc diu amb quin compte s'ha d'executar. Les captures són a `docs/evidencies/M1/vistes/`.

## Transaccions (M1)

`db/13_transaccions.sql` crea dos procediments. Cadascun fa tota l'operació dins d'una transacció i, davant de qualsevol error, ho desfà tot i retorna l'error a qui l'ha cridat:

| Procediment | Què fa |
|---|---|
| `comprar_objecte(id_usuari, id_objecte)` | insereix la compra i descompta el preu del saldo |
| `recarregar_monedes(id_usuari, id_metode, import_eur)` | insereix la recàrrega i suma les monedes al saldo (1 € = 100 monedes) |

```sql
CALL comprar_objecte(13, 2);
CALL recarregar_monedes(13, 1, 10.00);
```

Les proves són a `proves/transaccions/proves_transaccions.sql` i s'executen amb `root`, d'una en una. Inclouen una compra i una recàrrega correctes i els errors provocats (saldo insuficient, objecte o mètode inexistent, mètode d'un altre usuari, import negatiu i compte suspès), i acaben deixant les dades com estaven. Les captures són a `docs/evidencies/M1/transaccions/`.

## Proves d'aïllament (M1)

Els guions de `proves/aillament/` no s'executen de cop: cada pas es copia a mà en una de dues sessions de MySQL obertes alhora. Cal obrir dues terminals i, a cadascuna:

```bash
docker exec -it BBDD_Videojocs mysql -u root -p plataforma_jocs
```

La terminal 1 és la sessió A i la terminal 2 és la sessió B. Cada pas del guió diu a quina sessió toca.

| Guió | Què demostra | Com s'evita |
|---|---|---|
| `01_lectura_bruta.sql` | lectura bruta amb `READ UNCOMMITTED` | `READ COMMITTED` |
| `02_no_repetible.sql` | lectura no repetible amb `READ COMMITTED` | `REPEATABLE READ` |
| `03_fantasma.sql` | lectura fantasma amb `READ COMMITTED` | `REPEATABLE READ` |
| `04_doble_despesa.sql` | dues compres alhora gasten el mateix saldo | procediment `comprar_objecte` (`SELECT ... FOR UPDATE`) |

Tots fan servir l'usuari 14. Amb la base de dades acabada de carregar (`docker compose down -v` i `docker compose up -d`) té 4800 monedes i 3 compres, i els valors dels comentaris dels guions parteixen d'aquí.

Cada guió té dues parts (el problema i la solució) i acaba restaurant les dades, de manera que es poden executar en qualsevol ordre. Als guions 03 i 04, l'id del `DELETE` de la restauració s'ha de canviar pel que retorni `SELECT LAST_INSERT_ID();` en aquella execució.

El guió 04 necessita els procediments de `db/13_transaccions.sql`. A la part 2, la sessió B es queda esperant fins que la sessió A fa `COMMIT`; si passen més de 50 segons falla amb l'error 1205.

Les captures de cada prova són a `docs/evidencies/M1/aillament/`, en una carpeta per guió, amb la solució a la subcarpeta `solucio/`.

## Bastionament i CIS (M2)

### Configuració

`config/mysql/bastionament.cnf` es munta a `/etc/mysql/conf.d/` només de lectura, i MySQL el llegeix en arrencar. Cada opció porta a sobre, en un comentari, el número del control CIS que resol.

`config/mysql/diccionari.txt` és la llista de paraules que `validate_password` no deixa posar dins d'una contrasenya.

### Root

Només existeix `root@localhost`, perquè el compose posa `MYSQL_ROOT_HOST: localhost`. Des de fora del contenidor root no pot entrar. Per fer-ho cal entrar-hi amb la mateixa comanda de la posada en marxa:

```bash
docker exec -it BBDD_Videojocs mysql -u root -p plataforma_jocs
```

### Contrasenyes i comptes

`db/00_validate.sql` instal·la `validate_password` abans que es creï cap compte. La política és STRONG, amb un mínim de 15 caràcters, sense el nom d'usuari i sense paraules del diccionari.

Ja no hi ha `MYSQL_USER`, així que cap compte té `ALL` sobre la base de dades. L'únic compte amb tots els permisos és root, i només en local.

Tots els comptes de prova són a `localhost`. S'hi entra igual que amb root, canviant `-u root` pel nom del compte.

### Controls CIS

Hem revisat 12 controls del CIS Oracle MySQL Enterprise Edition 8.0 Benchmark v1.5.0. Les captures són a `docs/evidencies/M2/cis/abans/` i `docs/evidencies/M2/cis/despres/`.

| Control | Què comprova |
|---|---|
| 2.8 | no es poden repetir contrasenyes antigues |
| 2.9 | cal la contrasenya actual per canviar-la |
| 4.2 | no hi ha base de dades de prova |
| 4.8 | `secure_file_priv` limitat a una carpeta |
| 4.9 | `sql_mode` inclou `STRICT_ALL_TABLES` |
| 6.4 | `log-raw` a OFF al fitxer de configuració |
| 7.4 | les contrasenyes caduquen |
| 7.5 | política de contrasenyes (`validate_password`) |
| 7.6 | cap compte amb host `'%'` |
| 7.7 | no hi ha comptes anònims |
| 8.1 | només connexions xifrades |
| 8.3 | límit de connexions per usuari |

## Matriu RBAC (M2)

S = SELECT, U = UPDATE, E = EXECUTE, — = cap privilegi.

| Rol | v_perfil_usuaris | v_tutors | v_compres_jugador | v_missatges_denunciats | v_gestio_usuaris | v_moderacio_denuncies | comprar_objecte | recarregar_monedes |
|---|---|---|---|---|---|---|---|---|
| Administrador | S | S | — | S | S, U(id_rol, estat) | S | — | — |
| Moderador | S | — | — | S | — | S, U(estat, id_moderador) | — | — |
| Auditor | S | S | — | — | — | S | — | — |
| Jugador | — | — | S | — | — | — | E | E |
| Aplicació | S | — | — | — | — | — | E | E |

| Compte | Rol |
|---|---|
| santanaelena | rol_administrador |
| renatobartolome | rol_moderador |
| ojedajuan-jose | rol_auditor |
| jordiarranz / hroura | rol_jugador |
| (compte de l'app, M3) | rol_aplicacio |

## Proves de permisos i bastionament (M2)

Els guions de `proves/rbac/` s'executen amb el compte de cada rol, entrant igual que amb root però canviant `-u root` pel compte que diu la taula:

```bash
docker exec -it BBDD_Videojocs mysql -u santanaelena -p plataforma_jocs
```

| Guió | Compte | Què prova |
|---|---|---|
| `01_administrador.sql` | `santanaelena` | veu i canvia només `id_rol` i `estat` per `v_gestio_usuaris`; la resta ha de donar error |
| `02_moderador.sql` | `renatobartolome` | resol denúncies sense veure qui les ha fet |
| `03_auditor.sql` | `ojedajuan-jose` | només pot llegir |
| `04_jugador_13.sql` | `jordiarranz` | compra i recarrega amb el seu id; amb el d'un altre jugador dona l'error 1644 |
| `05_jugador_15.sql` | `hroura` | només veu les seves compres |
| `06_aplicacio.sql` | root | mira els permisos del rol `rol_aplicacio` (el compte arriba a M3) |
| `99_restaurar.sql` | root | restaura les dades després de `04_jugador_13.sql`, perquè els procediments fan `COMMIT` |

Les proves que escriuen dades acaben amb `ROLLBACK`, excepte les del jugador, que es restauren amb `99_restaurar.sql`.

Els guions de `proves/bastionament/` comproven que root només entra des de dins del contenidor, que les contrasenyes febles es rebutgen (error 1819) i que un compte no pot canviar la contrasenya sense dir l'actual (`03_contrasenya_hroura.sql`, amb `hroura`). Que root no pot entrar des de fora no té guió: es veu a la captura `root_des_de_fora.png`.

Les captures són a `docs/evidencies/M2/rbac/` i `docs/evidencies/M2/bastionament/`, i l'informe a `docs/SBD_Grupo4_M2.pdf`.

## Permisos nous (M3)

A M3 la matriu RBAC creix amb les vistes de l'aplicació i de l'emmascarament. S = SELECT, U = UPDATE, I = INSERT.

| Vista (M3) | Administrador | Moderador | Auditor | Jugador | Aplicació |
|---|---|---|---|---|---|
| `v_tutors_complet` | S | — | — | — | — |
| `v_tutors_emmascarat` | — | — | S | — | — |
| `v_metodes_emmascarat` | S | — | S | — | — |
| `v_app_login` | — | — | — | — | S, U(hash_contrasenya) |
| `v_app_registre` | — | — | — | — | I |
| `v_app_perfil`, `v_app_cataleg`, `v_app_compres`, `v_app_metodes`, `v_app_missatges_rebuts` | — | — | — | — | S |
| `v_app_missatges` | — | — | — | — | I(contingut, id_emissor, id_receptor) |

| Compte (M3) | Rol | Des d'on |
|---|---|---|
| app_jocs | rol_aplicacio | només des de la xarxa del projecte (`172.30.0.%`) i amb TLS |

## Aplicació de consola (M3)

### Com s'obre

L'aplicació corre en un contenidor propi. No arrenca amb `docker compose up`: s'obre quan es necessita, amb la base de dades ja en marxa.

```bash
docker compose up -d
docker compose run --rm aplicacio
```

La primera vegada construeix la imatge (`app/Dockerfile`) i espera que MySQL hagi acabat de carregar-ho tot.

Els cinc usuaris de prova entren amb el seu `nom_usuari` i la contrasenya `PROVES_PASSWORD` del `.env`. També es pot crear un jugador nou des del menú "Registrar-me". La resta d'usuaris de Faker no poden entrar: el seu hash és un valor aleatori, no un bcrypt.

### Què fa

| Opció | Llegeix o escriu | Com |
|---|---|---|
| Registrar-me | escriu | `INSERT` a `v_app_registre` (només deixa crear jugadors) |
| Iniciar sessió | llegeix | `v_app_login` i bcrypt a Python |
| Veure el perfil i el saldo | llegeix | `v_app_perfil` |
| Cercar objectes | llegeix | `v_app_cataleg` |
| Comprar un objecte | escriu | procediment `comprar_objecte` (M1) |
| Recarregar monedes | escriu | procediment `recarregar_monedes` (M1) |
| Les meves compres | llegeix | `v_app_compres` |
| Enviar un missatge / missatges rebuts | escriu / llegeix | `v_app_missatges` i `v_app_missatges_rebuts` |
| Canviar la contrasenya | escriu | `UPDATE` de `hash_contrasenya` a `v_app_login` |

### Seguretat de l'aplicació

- **Credencials:** l'app llegeix la connexió de l'entorn (`.env`). Al codi no hi ha cap contrasenya. El build no envia el `.env` a la imatge (`.dockerignore`).
- **Compte de MySQL propi:** `app_jocs` (`db/17_compte_aplicacio.sh`) només rep `rol_aplicacio`, només entra des de la xarxa del projecte i sempre amb TLS. No toca cap taula, només les vistes `v_app_*` (`db/16_vistes_app.sql`) i els dos procediments de M1.
- **Errors:** l'usuari només veu frases com "No s'ha pogut completar l'operació". L'error de MySQL, amb el codi i el missatge, va al registre `/projecte/logs/app.log`, dins del volum `app_logs`:

  ```bash
  docker compose run --rm aplicacio cat /projecte/logs/app.log
  ```

- **Contrasenyes:** bcrypt amb cost 12 i una sal aleatòria per a cada usuari (`app/seguretat.py`). Si l'usuari no existeix, també es calcula un bcrypt, perquè el temps de resposta no digui quins noms existeixen.
- **Consultes:** totes parametritzades (`app/operacions.py`), i tot el que escriu l'usuari es valida abans (`app/seguretat.py`).

## Injecció SQL (M3)

La branca `vulnerable` té la mateixa aplicació, però tres consultes enganxen el text de l'usuari dins de la sentència i el menú no el valida. **No s'ha de fusionar mai.**

| Funció | Consulta vulnerable | Tècnica |
|---|---|---|
| Cercar objectes | `... WHERE nom LIKE '%{text}%'` | in-band amb `UNION` |
| Registre: el nom està lliure? | `... WHERE nom_usuari = '{nom}'` | cega booleana |
| Iniciar sessió | `... WHERE nom_usuari = '{nom}'` | cega basada en temps, i `UNION` per entrar sense contrasenya |

Els atacs són a `proves/sqli/` (vegeu el seu README). Sobre `vulnerable` funcionen i sobre `main` fallen:

```bash
git switch vulnerable
docker compose run --rm --build aplicacio python /projecte/proves/sqli/01_inband_union.py
git switch main
docker compose run --rm --build aplicacio python /projecte/proves/sqli/01_inband_union.py
```

## Xifrat (M3)

### Columnes xifrades

`db/19_xifrat_columnes.sh` xifra `tutors.dni`, `tutors.telefon` i `metodes_pagament.titular` amb AES-256-CBC (`config/mysql/xifrat.cnf`). Cada valor porta el seu IV aleatori de 16 bytes al davant. La clau és el SHA-256 de `XIFRAT_CLAU` i es guarda a l'esquema `seguretat`, on no té permís cap rol. El `UNIQUE` del DNI es manté amb `dni_cerca`, un hash amb clau del DNI.

### Emmascarament

| Vista | Qui | Què veu |
|---|---|---|
| `v_tutors_complet` | administrador | DNI, email i telèfon sencers |
| `v_tutors_emmascarat` | auditor | `*****223N`, `j***@example.net`, `******001` |
| `v_metodes_emmascarat` | administrador i auditor | titular `A*** V***` i els 4 últims dígits |

### Xifrat en repòs

MySQL carrega `component_keyring_file` en arrencar (`config/mysql/keyring/`). Les claus es guarden al volum `db_keyring`. `db/21_xifrat_repos.sql` xifra els tablespaces de les taules amb dades confidencials o restringides i el tablespace `mysql`. `jocs`, `objectes` i `rols` són públiques i no es xifren. Els registres redo i undo i el binlog també van xifrats.

Per comprovar-ho:

```bash
docker exec -it BBDD_Videojocs mysql -u root -p -e "SELECT NAME, ENCRYPTION FROM information_schema.INNODB_TABLESPACES WHERE NAME LIKE 'plataforma_jocs/%' OR NAME = 'mysql';"
docker exec BBDD_Videojocs sh -c 'grep -c example.net /var/lib/mysql/plataforma_jocs/tutors.ibd'
```

El segon ha de donar `0`: al fitxer del disc ja no es pot llegir cap email.

El contenidor de MySQL corre amb l'usuari `mysql` (`user: mysql` al compose), perquè l'entrypoint no creï el fitxer del keyring com a root.
