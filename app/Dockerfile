# m3: imatge de l'aplicacio de consola
FROM python:3.12-slim

WORKDIR /projecte
COPY requirements.txt .
RUN pip install --no-cache-dir --root-user-action=ignore -r requirements.txt

COPY app/ app/

# l'app no corre com a root dins del contenidor
RUN useradd --create-home aplicacio && mkdir -p /projecte/logs && chown aplicacio /projecte/logs
USER aplicacio

WORKDIR /projecte/app
CMD ["python", "main.py"]
