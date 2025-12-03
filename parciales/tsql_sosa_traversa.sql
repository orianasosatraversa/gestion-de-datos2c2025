-- Parcial T-SQL 11/11/2025
-- Alumna: Sosa Traversa, Oriana
-- Legajo: 213.376-3

-- ENUNCIADO:
--A partir del año 2026, se va a incorportar un nuevo punto de venta con el codigo '28' para el deposito y '0028' para la factura. 
-- En dicho punto de venta se necesita mantener informacion de los rangos de fecha donde cada producto tuvo stock por debajo del punto de reposicion sin alcanzar al valor 0 o negativo. Se sabe que al implementar, todos los productos en stock van a tener una cantidad por encima del punto de reposicion y que cada tabla actual del modelo, ya posee un trigger instead of el cual no puede modificarse. Implementar dicha funcionalidad creando al menos 1 nueva tabla y usando triggers para su actualización 
-- NO HAY POSIBILIDAD DE QUE ALCANCE LOS NEGATIVOS!!!!!


CREATE TABLE rango_fecha(rango_id INT IDENTITY(1,1) PRIMARY KEY,
                        stoc_producto CHAR(8) NOT NULL,
                        fecha_inicio DATETIME NOT NULL,
                        fecha_fin DATETIME NULL
                        )
GO

CREATE TRIGGER tr_rango_reposicion 
ON Stock AFTER UPDATE
AS
BEGIN
    DECLARE @producto CHAR(8), @deposito CHAR(2), @cantidad DECIMAL(12,2), @reposicion DECIMAL(12,2)

    DECLARE cursor_depo CURSOR FOR
    SELECT s.stoc_producto, s.stoc_deposito, s.stoc_cantidad, s.stoc_punto_reposicion
    FROM INSERTED s
    WHERE s.stoc_deposito = '28'

    OPEN cursor_depo
    FETCH NEXT FROM cursor_depo INTO @producto, @deposito, @cantidad, @reposicion
    WHILE @@FETCH_STATUS = 0
    BEGIN
    IF @cantidad < @reposicion AND @cantidad > 0
        BEGIN
            IF NOT EXISTS (
                            SELECT 1 
                            FROM rango_fecha
                            WHERE stoc_producto = @producto AND fecha_fin IS NULL
                            )
                            INSERT INTO rango_fecha VALUES (@producto, GETDATE())
        END
    IF @cantidad >= @reposicion 
    -- Segun lo indicado por el profesor, se entiende que NO hay posibilidad de que alcance los negativos, por lo que podria usarse un ELSE en vez del IF @cantidad >= @reposicion.
        BEGIN
            UPDATE rango_fecha
            SET fecha_fin = GETDATE()
            WHERE stoc_producto = @producto AND fecha_fin IS NULL
        END

        FETCH NEXT FROM cursor_depo INTO @producto, @deposito, @cantidad, @reposicion
    END
    
    CLOSE cursor_depo
    DEALLOCATE cursor_depo
END
GO