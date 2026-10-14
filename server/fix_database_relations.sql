-- ================================================================
-- SCRIPT DE CORRECCIÓN DE RELACIONES - geometry_world
-- Geometry World Videojuego – Base de Datos MySQL
-- Servidor: 145.79.2.196:3306
-- ================================================================
--
-- INSTRUCCIONES:
--   Ejecutar este script con una cuenta que tenga privilegios de
--   SUPER / REFERENCES / GRANT OPTION. Ejemplo:
--
--     mysql -h 145.79.2.196 -u root -p geometry_world < fix_database_relations.sql
--
--   O pegar el contenido directamente en phpMyAdmin / MySQL Workbench
--   usando la cuenta root o administrativa.
--
-- ================================================================
-- PASO 1: Otorgar el privilegio REFERENCES a gw_user (para el futuro)
-- ================================================================

GRANT REFERENCES ON geometry_world.* TO 'gw_user'@'%';
FLUSH PRIVILEGES;

-- ================================================================
-- PASO 2: Aplicar todas las FOREIGN KEYS faltantes
-- ================================================================

SET FOREIGN_KEY_CHECKS = 0;

-- ----------------------------
-- sala: sala_usuario → usuario.usuario_id
-- El profesor que creó la sala es un usuario del sistema.
-- ----------------------------
ALTER TABLE sala
    ADD CONSTRAINT fk_sala_usuario
        FOREIGN KEY (sala_usuario)
        REFERENCES usuario(usuario_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- ----------------------------
-- sala_pregunta: sala_id → sala.sala_id
-- sala_pregunta: pregunta_id → pregunta.pregunta_id
-- Tabla pivote que asigna preguntas a salas.
-- Si se elimina la sala o la pregunta, se elimina la asignación (CASCADE).
-- ----------------------------
ALTER TABLE sala_pregunta
    ADD CONSTRAINT fk_sp_sala
        FOREIGN KEY (sala_id)
        REFERENCES sala(sala_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_sp_pregunta
        FOREIGN KEY (pregunta_id)
        REFERENCES pregunta(pregunta_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE;

-- ----------------------------
-- sala_localizacion: sala_id → sala.sala_id
-- sala_localizacion: local_id → localizacion.local_id
-- Tabla pivote que asigna localizaciones personalizadas a salas.
-- ----------------------------
ALTER TABLE sala_localizacion
    ADD CONSTRAINT fk_sl_sala
        FOREIGN KEY (sala_id)
        REFERENCES sala(sala_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_sl_localizacion
        FOREIGN KEY (local_id)
        REFERENCES localizacion(local_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE;

-- ----------------------------
-- estudiante_resultado: sala_id → sala.sala_id
-- estudiante_resultado: local_id → localizacion.local_id
-- Si se elimina la sala se eliminan los resultados (CASCADE).
-- No se puede eliminar una localización si tiene resultados (RESTRICT).
-- ----------------------------
ALTER TABLE estudiante_resultado
    ADD CONSTRAINT fk_er_sala
        FOREIGN KEY (sala_id)
        REFERENCES sala(sala_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE,
    ADD CONSTRAINT fk_er_localizacion
        FOREIGN KEY (local_id)
        REFERENCES localizacion(local_id)
        ON DELETE RESTRICT
        ON UPDATE CASCADE;

-- ----------------------------
-- permiso: Recrear tabla correctamente.
-- ESTADO ORIGINAL: columnas mal tipadas (int en lugar de varchar/int correctos),
--   sin PK, sin FK. La tabla estaba vacía, es seguro recrearla.
-- ----------------------------
DROP TABLE IF EXISTS permiso;
CREATE TABLE permiso (
    perm_id   INT UNSIGNED NOT NULL AUTO_INCREMENT,
    perm_rol  INT UNSIGNED NOT NULL COMMENT 'Rol al que aplica este permiso',
    perm_desc VARCHAR(200) NOT NULL  COMMENT 'Descripción del permiso',
    PRIMARY KEY (perm_id),
    KEY idx_permiso_rol (perm_rol),
    CONSTRAINT fk_permiso_rol
        FOREIGN KEY (perm_rol)
        REFERENCES rol(rol_id)
        ON DELETE CASCADE
        ON UPDATE CASCADE
) ENGINE=InnoDB DEFAULT CHARSET=utf8mb4 COLLATE=utf8mb4_general_ci
  COMMENT='Permisos asociados a cada rol del sistema';

SET FOREIGN_KEY_CHECKS = 1;

-- ================================================================
-- VERIFICACIÓN: Ver todas las FKs resultantes
-- ================================================================
SELECT
    TABLE_NAME         AS 'Tabla',
    COLUMN_NAME        AS 'Columna',
    CONSTRAINT_NAME    AS 'Constraint',
    REFERENCED_TABLE_NAME  AS 'Referencia tabla',
    REFERENCED_COLUMN_NAME AS 'Referencia columna'
FROM information_schema.KEY_COLUMN_USAGE
WHERE TABLE_SCHEMA = 'geometry_world'
  AND REFERENCED_TABLE_NAME IS NOT NULL
ORDER BY TABLE_NAME, CONSTRAINT_NAME;
