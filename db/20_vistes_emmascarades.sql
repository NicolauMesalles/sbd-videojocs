-- m3: emmascarament a les vistes
-- les vistes desxifren amb les funcions de seguretat (s'executen com a root, SQL SECURITY DEFINER)
-- i cada rol veu nomes el que necessita. cap rol te permis sobre l'esquema seguretat ni sobre les taules

USE plataforma_jocs;

-- auditor: sap que el tutor existeix i com contactar-lo a grans trets, pero no veu el dni ni el telefon sencers
CREATE VIEW v_tutors_emmascarat AS
SELECT id_tutor, nom, cognoms,
       CONCAT('*****', RIGHT(seguretat.desxifrar(dni), 4)) AS dni,
       CONCAT(LEFT(email, 1), '***@', SUBSTRING_INDEX(email, '@', -1)) AS email,
       CONCAT('******', RIGHT(seguretat.desxifrar(telefon), 3)) AS telefon
FROM tutors;

-- administrador: es qui ha de poder trucar al tutor d'un menor (LOPDGDD art. 7), aixi que el veu sencer
CREATE VIEW v_tutors_complet AS
SELECT id_tutor, nom, cognoms,
       seguretat.desxifrar(dni) AS dni,
       email,
       seguretat.desxifrar(telefon) AS telefon
FROM tutors;

-- metodes de pagament: del titular nomes la inicial del nom i del darrer cognom
CREATE VIEW v_metodes_emmascarat AS
SELECT id_metode, id_usuari, tipus,
       CONCAT(LEFT(seguretat.desxifrar(titular), 1), '*** ',
              LEFT(SUBSTRING_INDEX(seguretat.desxifrar(titular), ' ', -1), 1), '***') AS titular,
       ultims4
FROM metodes_pagament;

GRANT SELECT ON v_tutors_emmascarat TO rol_auditor;
GRANT SELECT ON v_metodes_emmascarat TO rol_auditor;
GRANT SELECT ON v_tutors_complet TO rol_administrador;
GRANT SELECT ON v_metodes_emmascarat TO rol_administrador;
