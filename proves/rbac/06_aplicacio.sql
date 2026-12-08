-- el compte de l'app no existeix fins a m3, aixi q no podem entrar amb el rol
-- el q fem es mirar els permisos q te el rol, nomes ha de tenir SELECT a v_perfil_usuaris i EXECUTE dels dos procediments
-- res de DROP ni ALTER ni DELETE
SHOW GRANTS FOR rol_aplicacio;
