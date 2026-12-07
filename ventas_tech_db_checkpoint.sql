-- Motor utilizado: Microsoft SQL Server (SSMS)
-- Entrega de checkpoint: modelo TechStore y los 25 registros indicados en la consigna.

IF DB_ID(N'Ventas_Tech_DB') IS NULL
    CREATE DATABASE [Ventas_Tech_DB];
GO

USE [Ventas_Tech_DB];
GO

SET NOCOUNT ON;
SET XACT_ABORT ON;
GO

-- === SECCIÓN 1: DROP TABLES ===
-- Eliminar primero tablas dependientes para respetar las claves foráneas.
DROP TABLE IF EXISTS dbo.ventas;
DROP TABLE IF EXISTS dbo.productos;
DROP TABLE IF EXISTS dbo.clientes;
DROP TABLE IF EXISTS dbo.categorias;
-- Elimina también la tabla adicional que puede haber quedado de la versión RetailPro de cinco tablas.
DROP TABLE IF EXISTS dbo.territorios;
GO

-- === SECCIÓN 2: CREATE TABLES ===
CREATE TABLE dbo.categorias (
    id_categoria INT NOT NULL CONSTRAINT PK_categorias PRIMARY KEY,
    nombre_categoria VARCHAR(50) NOT NULL,
    descripcion VARCHAR(200) NULL,
    CONSTRAINT UQ_categorias_nombre UNIQUE (nombre_categoria)
);

CREATE TABLE dbo.clientes (
    id_cliente INT NOT NULL CONSTRAINT PK_clientes PRIMARY KEY,
    nombre VARCHAR(100) NOT NULL,
    email VARCHAR(100) NULL,
    ciudad VARCHAR(50) NULL,
    fecha_registro DATE NOT NULL,
    CONSTRAINT UQ_clientes_email UNIQUE (email)
);

CREATE TABLE dbo.productos (
    id_producto INT NOT NULL CONSTRAINT PK_productos PRIMARY KEY,
    nombre_producto VARCHAR(100) NOT NULL,
    id_categoria INT NOT NULL,
    precio DECIMAL(10,2) NOT NULL,
    stock INT NOT NULL CONSTRAINT DF_productos_stock DEFAULT (0),
    activo BIT NOT NULL CONSTRAINT DF_productos_activo DEFAULT (1),
    CONSTRAINT FK_productos_categorias FOREIGN KEY (id_categoria)
        REFERENCES dbo.categorias (id_categoria),
    CONSTRAINT CK_productos_precio CHECK (precio >= 0),
    CONSTRAINT CK_productos_stock CHECK (stock >= 0)
);

CREATE TABLE dbo.ventas (
    id_venta INT NOT NULL CONSTRAINT PK_ventas PRIMARY KEY,
    id_cliente INT NOT NULL,
    id_producto INT NOT NULL,
    cantidad INT NOT NULL,
    precio_unitario DECIMAL(10,2) NOT NULL,
    fecha_venta DATE NOT NULL,
    CONSTRAINT FK_ventas_clientes FOREIGN KEY (id_cliente)
        REFERENCES dbo.clientes (id_cliente),
    CONSTRAINT FK_ventas_productos FOREIGN KEY (id_producto)
        REFERENCES dbo.productos (id_producto),
    CONSTRAINT CK_ventas_cantidad CHECK (cantidad > 0),
    CONSTRAINT CK_ventas_precio_unitario CHECK (precio_unitario >= 0)
);
GO

-- === SECCIÓN 3: INSERT DATA ===
-- Orden de carga: categorías y clientes, luego productos y por último ventas.
INSERT INTO dbo.categorias (id_categoria, nombre_categoria, descripcion) VALUES
    (1, 'Computación',    'Laptops, PCs y monitores'),
    (2, 'Accesorios',     'Periféricos y complementos'),
    (3, 'Audio',          'Auriculares y parlantes'),
    (4, 'Almacenamiento', 'Discos y memorias');

INSERT INTO dbo.clientes (id_cliente, nombre, email, ciudad, fecha_registro) VALUES
    (1, 'María López',  'maria@mail.com',  'Buenos Aires', '2024-01-05'),
    (2, 'Carlos Ruiz',  'carlos@mail.com', 'Córdoba',      '2024-01-10'),
    (3, 'Ana Gómez',    'ana@mail.com',    'Rosario',      '2024-02-01'),
    (4, 'Pedro Sanz',   'pedro@mail.com',  'Mendoza',      '2024-02-15'),
    (5, 'Laura Torres', 'laura@mail.com', 'Tucumán',       '2024-03-01');

INSERT INTO dbo.productos (id_producto, nombre_producto, id_categoria, precio, stock, activo) VALUES
    (1, 'Laptop Pro 15',      1, 1200.00, 15, 1),
    (2, 'Mouse Inalámbrico',  2,   28.00, 80, 1),
    (3, 'Monitor 4K 27',      1,  450.00, 12, 1),
    (4, 'Auriculares BT Pro', 3,  120.00, 35, 1),
    (5, 'SSD Externo 1TB',    4,  130.00, 18, 1),
    (6, 'Teclado Mecánico',   2,   95.00, 40, 1);

INSERT INTO dbo.ventas (id_venta, id_cliente, id_producto, cantidad, precio_unitario, fecha_venta) VALUES
    ( 1, 1, 1, 2, 1200.00, '2024-03-05'),
    ( 2, 2, 2, 5,   28.00, '2024-03-06'),
    ( 3, 3, 3, 1,  450.00, '2024-03-07'),
    ( 4, 1, 4, 2,  120.00, '2024-03-08'),
    ( 5, 4, 5, 3,  130.00, '2024-03-10'),
    ( 6, 2, 6, 4,   95.00, '2024-03-11'),
    ( 7, 5, 1, 1, 1200.00, '2024-03-12'),
    ( 8, 3, 2, 8,   28.00, '2024-03-13'),
    ( 9, 4, 4, 1,  120.00, '2024-03-14'),
    (10, 5, 3, 2,  450.00, '2024-03-15');
GO

-- === SECCIÓN 4: VALIDACIÓN ===
-- Devolverán 4, 5, 6 y 10 filas respectivamente.
SELECT * FROM dbo.categorias;
SELECT * FROM dbo.clientes;
SELECT * FROM dbo.productos;
SELECT * FROM dbo.ventas;

-- Pruebas de FK: cada inserción inválida debe ser rechazada (error 547).
-- Las transacciones se revierten; no agregan registros a las tablas.
BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.ventas (id_venta, id_cliente, id_producto, cantidad, precio_unitario, fecha_venta)
    VALUES (999, 999, 1, 1, 1200.00, '2024-03-16');
    ROLLBACK TRANSACTION;
    THROW 50001, 'FALLO: se aceptó una venta con cliente inexistente.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() = 547
        PRINT 'OK: la FK rechazó el cliente inexistente.';
    ELSE
        THROW;
END CATCH;

BEGIN TRY
    BEGIN TRANSACTION;
    INSERT INTO dbo.ventas (id_venta, id_cliente, id_producto, cantidad, precio_unitario, fecha_venta)
    VALUES (1000, 1, 999, 1, 1200.00, '2024-03-16');
    ROLLBACK TRANSACTION;
    THROW 50002, 'FALLO: se aceptó una venta con producto inexistente.', 1;
END TRY
BEGIN CATCH
    IF XACT_STATE() <> 0 ROLLBACK TRANSACTION;
    IF ERROR_NUMBER() = 547
        PRINT 'OK: la FK rechazó el producto inexistente.';
    ELSE
        THROW;
END CATCH;
GO
