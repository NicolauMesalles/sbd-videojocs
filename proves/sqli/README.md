# Proves d'injecció SQL (M3)

Els quatre atacs criden les funcions de `app/operacions.py` amb el text que escriuria l'atacant. Es fan sobre la branca `vulnerable` (funcionen) i sobre `main` (fallen).

| Guió | Tècnica | On ataca |
|---|---|---|
| `01_inband_union.py` | in-band amb `UNION` | Cercar objectes |
| `02_cega_booleana.py` | cega booleana | Registre: "el nom està lliure?" |
| `03_cega_temps.py` | cega basada en temps (`SLEEP`) | Iniciar sessió |
| `04_bypass_login.py` | in-band amb `UNION` (entrar sense contrasenya) | Iniciar sessió |

La imatge de l'app copia `app/` quan es construeix, així que després de canviar de branca cal reconstruir-la (`--build`):

```bash
git switch vulnerable
docker compose run --rm --build aplicacio python /projecte/proves/sqli/01_inband_union.py
```
