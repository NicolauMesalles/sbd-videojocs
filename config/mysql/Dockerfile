# imatge de mysql amb la configuracio a dins.
# a windows els fitxers muntats amb un bind mount surten com a world-writable i mysql
# ignora els .cnf que tothom pot escriure. copiant-los aqui amb 0644 s'apliquen a qualsevol so
FROM mysql:8.4
COPY --chmod=0644 bastionament.cnf xifrat.cnf /etc/mysql/conf.d/
COPY --chmod=0644 diccionari.txt /etc/mysql/diccionari.txt
