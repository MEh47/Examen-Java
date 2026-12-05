CREATE DATABASE IF NOT EXISTS true_shine_db
  CHARACTER SET utf8mb4
  COLLATE utf8mb4_unicode_ci;

USE true_shine_db;

CREATE TABLE IF NOT EXISTS clientes (
    id_cliente      INT AUTO_INCREMENT PRIMARY KEY,
    rut             VARCHAR(15)  NOT NULL UNIQUE,
    nombre_completo VARCHAR(120) NOT NULL,
    correo          VARCHAR(120) NOT NULL,
    telefono        VARCHAR(20)  NOT NULL,
    creado_en       TIMESTAMP DEFAULT CURRENT_TIMESTAMP,

    CONSTRAINT chk_cliente_rut_no_vacio    CHECK (CHAR_LENGTH(TRIM(rut)) > 0),
    CONSTRAINT chk_cliente_nombre_no_vacio CHECK (CHAR_LENGTH(TRIM(nombre_completo)) > 0),
    CONSTRAINT chk_cliente_correo_valido   CHECK (correo LIKE '%@%.%'),
    CONSTRAINT chk_cliente_tel_no_vacio    CHECK (CHAR_LENGTH(TRIM(telefono)) > 0)
);

CREATE TABLE IF NOT EXISTS vehiculos (
    id_vehiculo      INT AUTO_INCREMENT PRIMARY KEY,
    id_cliente       INT NOT NULL,
    codigo_unico     VARCHAR(7) NOT NULL UNIQUE, -- Formato: AA-0000 (C5)
    tipo_vehiculo    ENUM('SEDAN', 'SUV_CAMIONETA') NOT NULL,
    modelo           VARCHAR(80) NOT NULL,
    anio             INT NOT NULL,
    tipo_servicio    ENUM('LAVADO_NORMAL', 'LAVADO_INTENSO', 'LAVADO_INTERNO') NOT NULL,
    cantidad_puertas INT NOT NULL,
    valor_calculado  INT NOT NULL,
    estado           ENUM('INGRESADO', 'EN_LAVADO_PULIDO', 'LISTO_PARA_ENTREGA', 'ENTREGADO')
                     NOT NULL DEFAULT 'INGRESADO',
    creado_en        TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    actualizado_en   TIMESTAMP DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,

    CONSTRAINT fk_vehiculo_cliente
        FOREIGN KEY (id_cliente) REFERENCES clientes(id_cliente)
        ON DELETE RESTRICT
        ON UPDATE CASCADE,

    CONSTRAINT chk_codigo_formato CHECK (
        CHAR_LENGTH(codigo_unico) = 7
        AND SUBSTRING(codigo_unico, 3, 1) = '-'
        AND BINARY SUBSTRING(codigo_unico, 1, 1) BETWEEN 'A' AND 'Z'
        AND BINARY SUBSTRING(codigo_unico, 2, 1) BETWEEN 'A' AND 'Z'
        AND SUBSTRING(codigo_unico, 4, 1) BETWEEN '0' AND '9'
        AND SUBSTRING(codigo_unico, 5, 1) BETWEEN '0' AND '9'
        AND SUBSTRING(codigo_unico, 6, 1) BETWEEN '0' AND '9'
        AND SUBSTRING(codigo_unico, 7, 1) BETWEEN '0' AND '9'
    ),
    CONSTRAINT chk_vehiculo_modelo_no_vacio
        CHECK (CHAR_LENGTH(TRIM(modelo)) > 0),
    CONSTRAINT chk_vehiculo_anio_rango
        CHECK (anio BETWEEN 1990 AND 2026),
    CONSTRAINT chk_vehiculo_puertas_rango
        CHECK (cantidad_puertas BETWEEN 2 AND 4),
    CONSTRAINT chk_vehiculo_valor_no_negativo
        CHECK (valor_calculado >= 0)
);

-- Indices
DROP PROCEDURE IF EXISTS sp_crear_indice_si_no_existe;
DELIMITER //
CREATE PROCEDURE sp_crear_indice_si_no_existe(
    IN p_tabla VARCHAR(64),
    IN p_indice VARCHAR(64),
    IN p_columnas VARCHAR(255)
)
BEGIN
    IF NOT EXISTS (
        SELECT 1
        FROM information_schema.statistics
        WHERE table_schema = DATABASE()
          AND table_name = p_tabla
          AND index_name = p_indice
    ) THEN
        SET @sql = CONCAT('CREATE INDEX ', p_indice, ' ON ', p_tabla, ' (', p_columnas, ')');
        PREPARE stmt FROM @sql;
        EXECUTE stmt;
        DEALLOCATE PREPARE stmt;
    END IF;
END //
DELIMITER ;

CALL sp_crear_indice_si_no_existe('clientes',  'idx_clientes_nombre',  'nombre_completo');
CALL sp_crear_indice_si_no_existe('clientes',  'idx_clientes_rut',     'rut');
CALL sp_crear_indice_si_no_existe('vehiculos', 'idx_vehiculos_tipo',   'tipo_vehiculo');
CALL sp_crear_indice_si_no_existe('vehiculos', 'idx_vehiculos_estado', 'estado');

DROP PROCEDURE IF EXISTS sp_crear_indice_si_no_existe;

CREATE OR REPLACE VIEW v_vehiculos_detalle AS
SELECT
    v.id_vehiculo,
    v.codigo_unico,
    v.tipo_vehiculo,
    v.modelo,
    v.anio,
    v.tipo_servicio,
    v.cantidad_puertas,
    v.estado,
    v.valor_calculado,
    c.id_cliente,
    c.rut,
    c.nombre_completo AS cliente_nombre,
    c.correo,
    c.telefono
FROM vehiculos v
INNER JOIN clientes c ON v.id_cliente = c.id_cliente;

-- Inserts
INSERT IGNORE INTO clientes (rut, nombre_completo, correo, telefono) VALUES
('18.452.910-3', 'Camila Soto Rojas', 'camila.soto@ejemplo.cl', '+56981234567'),
('16.908.341-K', 'Diego Morales Vera', 'diego.morales@ejemplo.cl', '+56974561238');

INSERT IGNORE INTO vehiculos (
    id_cliente, codigo_unico, tipo_vehiculo, modelo, anio,
    tipo_servicio, cantidad_puertas, valor_calculado, estado
)
SELECT
    c.id_cliente,
    d.codigo_unico,
    d.tipo_vehiculo,
    d.modelo,
    d.anio,
    d.tipo_servicio,
    d.cantidad_puertas,
    d.valor_calculado,
    d.estado
FROM (
    SELECT '18.452.910-3' AS rut, 'BD-6723' AS codigo_unico, 'SEDAN' AS tipo_vehiculo, 'Toyota Corolla' AS modelo, 2021 AS anio, 'LAVADO_INTENSO' AS tipo_servicio, 4 AS cantidad_puertas, 45000 AS valor_calculado, 'INGRESADO' AS estado
    UNION ALL
    SELECT '18.452.910-3', 'DS-3123', 'SUV_CAMIONETA', 'Hyundai Tucson', 2023, 'LAVADO_INTERNO', 4, 50000, 'EN_LAVADO_PULIDO'
    UNION ALL
    SELECT '16.908.341-K', 'FC-1049', 'SEDAN', 'Mazda 3', 2019, 'LAVADO_NORMAL', 4, 40000, 'LISTO_PARA_ENTREGA'
) AS d
INNER JOIN clientes c ON c.rut = d.rut;