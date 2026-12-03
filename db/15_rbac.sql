-- m2: control d'acces amb rols (rbac)
-- els permisos es donen als rols i no als comptes, i els rols de negoci nomes veuen vistes i procediments
-- s'executa despres de 14_comptes_prova.sh, que crea els comptes amb els permisos directes de m1

USE plataforma_jocs;

-- 1. vistes noves per a les dues operacions d'escriptura que necessiten els rols

-- l'administrador canvia el rol i l'estat dels usuaris (R08), sense veure dades personals
-- data_naixement no hi es, aixi ningu la pot canviar a traves de les vistes (R01)
CREATE VIEW v_gestio_usuaris AS
SELECT id_usuari, nom_usuari, id_rol, estat
FROM usuaris;

-- el moderador resol denuncies, sense veure qui ha denunciat (id_denunciant no hi es)
CREATE VIEW v_moderacio_denuncies AS
SELECT id_denuncia, id_missatge, motiu, data, estat, id_moderador
FROM denuncies;

-- 2. rols
CREATE ROLE rol_administrador, rol_moderador, rol_auditor, rol_jugador, rol_aplicacio;

-- 3. permisos de cada rol (matriu rbac)

-- administrador: consulta les vistes de gestio i nomes pot canviar id_rol i estat
GRANT SELECT ON v_perfil_usuaris TO rol_administrador;
GRANT SELECT ON v_tutors TO rol_administrador;
GRANT SELECT ON v_missatges_denunciats TO rol_administrador;
GRANT SELECT ON v_moderacio_denuncies TO rol_administrador;
GRANT SELECT, UPDATE (id_rol, estat) ON v_gestio_usuaris TO rol_administrador;

-- moderador: veu els missatges denunciats i nomes pot canviar l'estat i el moderador de la denuncia
GRANT SELECT ON v_perfil_usuaris TO rol_moderador;
GRANT SELECT ON v_missatges_denunciats TO rol_moderador;
GRANT SELECT, UPDATE (estat, id_moderador) ON v_moderacio_denuncies TO rol_moderador;

-- auditor: nomes lectura
GRANT SELECT ON v_perfil_usuaris TO rol_auditor;
GRANT SELECT ON v_tutors TO rol_auditor;
GRANT SELECT ON v_moderacio_denuncies TO rol_auditor;

-- jugador: les seves compres i les dues operacions de m1
GRANT SELECT ON v_compres_jugador TO rol_jugador;
GRANT EXECUTE ON PROCEDURE comprar_objecte TO rol_jugador;
GRANT EXECUTE ON PROCEDURE recarregar_monedes TO rol_jugador;

-- aplicacio: el compte es crea a m3, aqui nomes queda definit el minim que necessitara (tanca R05)
GRANT SELECT ON v_perfil_usuaris TO rol_aplicacio;
GRANT EXECUTE ON PROCEDURE comprar_objecte TO rol_aplicacio;
GRANT EXECUTE ON PROCEDURE recarregar_monedes TO rol_aplicacio;

-- 4. es treuen els permisos directes de m1: a partir d'ara arriben pel rol
REVOKE SELECT ON v_compres_jugador FROM 'jordiarranz'@'%', 'hroura'@'%';
REVOKE SELECT ON v_perfil_usuaris FROM 'renatobartolome'@'%', 'ojedajuan-jose'@'%';
REVOKE SELECT ON v_missatges_denunciats FROM 'renatobartolome'@'%';
REVOKE SELECT ON v_tutors FROM 'ojedajuan-jose'@'%';

-- 5. comptes nomes en local (CIS 7.6): les proves es fan amb docker exec, que entra per socket com a localhost
RENAME USER
  'santanaelena'@'%' TO 'santanaelena'@'localhost',
  'renatobartolome'@'%' TO 'renatobartolome'@'localhost',
  'ojedajuan-jose'@'%' TO 'ojedajuan-jose'@'localhost',
  'jordiarranz'@'%' TO 'jordiarranz'@'localhost',
  'hroura'@'%' TO 'hroura'@'localhost';

-- 6. cada compte rep el rol del seu usuari a la taula usuaris
GRANT rol_administrador TO 'santanaelena'@'localhost';
GRANT rol_moderador TO 'renatobartolome'@'localhost';
GRANT rol_auditor TO 'ojedajuan-jose'@'localhost';
GRANT rol_jugador TO 'jordiarranz'@'localhost', 'hroura'@'localhost';

-- 7. activate_all_roles_on_login esta a OFF: sense aixo el rol no s'activa en entrar
SET DEFAULT ROLE ALL TO
  'santanaelena'@'localhost',
  'renatobartolome'@'localhost',
  'ojedajuan-jose'@'localhost',
  'jordiarranz'@'localhost',
  'hroura'@'localhost';