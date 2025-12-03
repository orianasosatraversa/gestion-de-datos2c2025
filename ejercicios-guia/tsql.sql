-- T SQL


-- TABLAS TEMPORALES: se marcan con #. Es temporal. Se inicia cuando se crea y deja de existir cuando la sesión que la creó se cierra. A partir de que se corta la conexion deja de existir. Si eventualmente estuviera dentro de un proceso, no tendremos problema de duplicidad en cuanto a los nombres dado que la tabla la estoy llamando, el nombre real sera el nombre de la sesion + el nombre de la tabla.  


-- Existen dos formas de crearla: mediante un select o create table

SELECT *
INTO #cuentas_saldo_en0
FROM cuentas
WHERE cue_saldo = 0

select * from #cuentas_saldo_en0;


-- Si la tabla tiene dos numerales (##), es una tabla compartida para el resto de las sesiones concurrentes pero solamente en modo lectura. Solamente la sesion que la creo puede hacer inter, update y delete y la que cuando cieere la sesion hará el DROP de la tabla.

SELECT *
INTO ##cuentas_saldo_en0
FROM cuentas
WHERE cue_saldo = 0

CREATE TABLE #cuentas_saldo_en0
(
    cue_numero CHAR(12) PRIMARY KEY,
    cue_saldo NUMERIC(10,2),
    sucu_id INT,
    clie_id BIGINT
)


-- VISTAS:
-- las vistas estan dando un objeto de select permanente en la base de datos. En la vista se puede poner todo menos un ordenamiento porque el ordenamiento tiene que ser pensado para lo ultimo que se ejecuta. una view es un objeto permanente pero guarda solo el select

CREATE VIEW vw_sucursales_bancos AS
SELECT
    b.banc_codigo, b.banc_cuit, b.banc_nom,
    s.sucu_id, s.sucu_dir, ISNULL(s.sucu_num, 0) AS sucu_num
FROM bancos b INNER JOIN sucursales s
    ON b.banc_codigo = s.banc_codigo
WHERE banc_estado = 1
  AND sucu_estado = 1
GO

-- para ordenar

select * from vw_sucursales_bancos order by 1

-- Si la vista se va a utilizar solo para lectura, se puede utilizar todo lo visto. Si se va a usar con la idea de insertar nuevos registros, no se puede poner un JOIN dado que no sabe a que tabla insertar. Las operaciones de insert y delete son solo de una tabla a la vez (no puede contener habing ni group by)

CREATE VIEW vw_clientes AS
SELECT
    clie_apellido_rs, clie_nombres,
    clie_cuit, clie_alta
FROM clientes
WHERE clie_alta IS NOT NULL
WITH CHECK OPTION
GO

-- SI EN UNA VISTA PONGO POR EJEMPLO UNA CONDICION DE WHERE CLIENTE_ALTA IS NOT NULL. SI DESPUES INSERTO UN CLIE_ALTA = NULL, ESTO SERIA UNA INCONSISTENCIA EN LA INGENIERIA DE SOFTWARE, PORQUE LA VISTA HARIA ALGO QUE DESPUES NO PERMITE VER. PARA ESTO, EXISTEN LOS CONSTRAIN O RESTRICCIONES A LA VISTA.

-- EN ESTE CASO, WITH CHECK OPCION SIGNIFICA QUE CUANDO HAGA UN INSERT A LA VISTA, VA A CHEQUEAR QUE EL NUEVO REGISTRA CUMPLA LAS CONSDICIONES DEL WHERE, ES DECIR, QUE SE PUEDA VISUALIZAR DESDE LA PROPIA VISTA.



SELECT c.cue_numero, c.cue_saldo, s.banc_nom, s.sucu_id, s.sucu_num
FROM vw_sucursales_bancos s
INNER JOIN cuentas c
ON s.sucu_id = c.sucu_id
WHERE cue_saldo > 0
ORDER BY 1


-- ARBOL B E INDICES.

-- cuando lo va a resolver el motor de bases, no o trae como una vista sino que cambia el nombre del a vista como si fuera un select y despues trabaja todo con tablas. La vista es solo un select, por lo que eventualmente tenga indices, puedo acceder mediante en su indice. No es como un subselect en el from que se pierde la posibildiad de trabajar con indices -> el subselect en el from es todo acceso a memoria.



-- FUNCIONES: 
-- PUEDE O NO RECIBIR PARAMETROS Y DEVUELVE UN VALOR. NO ABRE TRANSACCIONES, NO CIERRA TRANSACCIONES, NO MODIFICA DATOS NI NADA. PUEDE LEER COSAS Y DEVOLVER UN VALOR.


-- STORE PROCEDURE:
-- Similar a una funcion, puede recibir parametros o no. Ademas de hacer lo que hace una funciones, tiene la posibilidad de realizar modificaciones en la base de datos (intert, modificar, guardar, abrir y cerrar transacciones, modificar parametros, crear tablas temporales, manejo de archivos).

-- Algo que tienen en comun es que, para que se invoquen, hay que llamarlas. Como una funcion es exlcusivamente de lectura, se puede llamar de un select. Con un store, se invoca de un EXECUTE.


-- TRIGGER
-- El trigger, al igual que el store procedure, puede modificar parametros, insertar guardar, etc datos, transacciones, etc. No se invoca nunca. Sucede a partir de la ocurrencia de un evento. Por ejemplo, insertamos un registro en una tabla y automaticamente se diparra un trigger. Los mas comunes son los triggers asociados a tablas.

-- Como se define una variable, como uso un cursor, será igual en los tres.


-------------------

CREATE ALTER DROP
FUNCTION 
NOMBRE
(PARAMETROS .....)
RETURN TIPO DE DATO AS 
BEGIN 
CUERPO DE LA FUNCION
END


-- SCALAR VALUED FUNCTION
CREATE FUNCTION fx_vigente (@fecha DATETIME)
RETURNS VARCHAR(2) AS
BEGIN
    IF @fecha IS NULL
    BEGIN
        RETURN 'SI'
    END
    IF DATEDIFF(DAY, CAST(@fecha AS DATE), CAST(GETDATE() AS DATE)) < 31
        RETURN 'SI'
    RETURN 'NO'
END
GO



CREATE FUNCTION fx_get_cliente (@cuitl CHAR(13))
RETURNS NVARCHAR(MAX) AS
BEGIN
    DECLARE @retorno NVARCHAR(105) = '' -- si no pongo el = '', si no se le asigna ningun valor luego, devuelve NULL. En este caso devuelve vacio ('').

    SELECT @retorno = clie_apellido_rs + ' ' + ISNULL(clie_nombres, '')
    FROM clientes WHERE clie_cuitl = @cuitl

    SET @retorno = UPPER(@retorno)

    RETURN @retorno
END
GO



CREATE FUNCTION fx_get_cliente (@cuitl CHAR(13))
RETURNS NVARCHAR(MAX) AS
BEGIN
    DECLARE @retorno NVARCHAR(105) = ''

    SELECT @retorno = clie_apellido_rs + ' ' + ISNULL(clie_nombres, '')
    FROM clientes WHERE clie_cuitl = @cuitl

    SET @retorno = UPPER(@retorno) -- sin la utilizacion de un select, esta seria la forma de asignarle un dato a una variable

    RETURN @retorno
END
GO

-- WHILE:

CREATE FUNCTION fx_calcula_interes (@numeroCuenta CHAR(12))
RETURNS REAL AS
BEGIN
    DECLARE @retorno REAL = 0, 
            @cont INT = 0, 
            @porc REAL = 0.57, 
            @importe REAL

    SELECT @importe = cue_saldo
    FROM cuentas 
    WHERE cue_numero = @numeroCuenta

    WHILE @importe > 0
    BEGIN
        SET @retorno = @retorno + ROUND((@importe / 100) * @porc, 2)
        SET @importe = @importe - 10000
        SET @porc = @porc + 0.03
        SET @cont = @cont + 1
        IF @cont = 5
            BREAK  -- PUEDE USARSE BREAK, CONTINUE O RETURN.
    END

    RETURN @retorno
END
GO

CREATE FUNCTION fx_calcula_descubierto (@numeroCuenta CHAR(12))
RETURNS INT AS
BEGIN
    DECLARE @retorno INT = 0

    SELECT @retorno = CASE 
                        WHEN DATEDIFF(DAY, clie_alta, CAST(GETDATE() AS DATE)) BETWEEN 2 AND 5 THEN -100
                        WHEN DATEDIFF(DAY, clie_alta, CAST(GETDATE() AS DATE)) > 5 THEN -1000
                        ELSE 0 
                      END
    FROM cuentas cu
    INNER JOIN clientes cl ON cu.clie_id = cl.clie_id
    WHERE cl.clie_baja IS NULL
      AND cl.clie_alta IS NOT NULL
      AND cu.cue_saldo IS NOT NULL
      AND cu.cue_numero = @numeroCuenta

    RETURN @retorno
END
GO


CREATE FUNCTION fx_valida_usuario (@login CHAR(8), @clave VARCHAR(12))
RETURNS BIT AS
BEGIN
    DECLARE @retorno BIT = 0
    IF EXISTS (
        SELECT 1 
        FROM usuarios 
        WHERE usuario = @login 
          AND HASHBYTES('SHA2_256', @clave) = clave
    )
        SET @retorno = 1

    RETURN @retorno
END
GO


CREATE FUNCTION fx_cursores()
RETURNS INT AS
BEGIN
    DECLARE @idlog INT, 
            @cantidad INT = 0, 
            @monto NUMERIC(10,2)

    DECLARE c_transfer CURSOR FOR
        SELECT idlog, monto
        FROM Transferencias
        WHERE confirmado = 'NO'
        ORDER BY idlog DESC

    OPEN c_transfer
    FETCH NEXT FROM c_transfer INTO @idlog, @monto
    WHILE (@@FETCH_STATUS = 0)
    BEGIN
        SET @cantidad = @cantidad + 1
        FETCH NEXT FROM c_transfer INTO @idlog, @monto
    END

    CLOSE c_transfer
    DEALLOCATE c_transfer
    RETURN @cantidad
END
GO


-- FUNCIONES DE MOTOR EJ SUBSTRING, CONVERT
-- FUNCIONES DE USUARIO

-- SE PUEDE USAR EN EL SELECT/ORDER BY, WHERE/HAVING, GROUP BY
-- EN INSERT/UPDATE PARA ASIGNAR VALOR.

SELECT dbo.fx_get_cliente(clie_cuitl) AS nombre,
       SUBSTRING(CONVERT(varchar(30), clie_baja, 120), 1, 10) AS fechaBaja
FROM clientes
WHERE dbo.fx_vigente(clie_baja) = 'NO'
ORDER BY 1

-- TABLE VALUED FUNCTION

CREATE FUNCTION fx_totalesSucursal (@bancoid INT)
RETURNS TABLE
AS
RETURN
(
    SELECT s.sucu_num, 
           s.sucu_dir,
           SUM(ISNULL(c.cue_saldo, 0)) AS 'Total'
    FROM sucursales s
    INNER JOIN cuentas c ON s.sucu_id = c.sucu_id
    WHERE s.sucu_estado = 1
      AND s.banc_codigo = @bancoid
    GROUP BY s.sucu_num, s.sucu_dir
)
GO



CREATE FUNCTION fx_totalesSucursal (@bancoid INT)
RETURNS TABLE
AS
RETURN
(
    SELECT s.sucu_num, s.sucu_dir,
           SUM(ISNULL(c.cue_saldo, 0)) AS 'Total'
    FROM sucursales s
    INNER JOIN cuentas c
        ON s.sucu_id = c.sucu_id
    WHERE s.sucu_estado = 1
      AND s.banc_codigo = @bancoid
    GROUP BY s.sucu_num, s.sucu_dir
)
GO


SELECT f.sucu_dir, f.sucu_num, f.Total, s.sucu_nombre
FROM fx_totalesSucursal(40) f
INNER JOIN sucursales s
ON f.sucu_num = s.sucu_num
ORDER BY 3 DESC, 2



-- funciones recursivas


-- ejercicio 11

CREATE FUNCTION FN_CALCULAR_CANT_EMPLEADOS (@empleado numeric(6,0))

returns int

as

	begin

		declare @cantidad int

		declare @emp_jefe numeric(6,0)

		declare @emp_codigo numeric(6,0)

				

		select @cantidad = count(*) from empleado where empl_jefe=@empleado and empl_codigo>@empleado

 

		if @cantidad = 0

			RETURN 0

		

		declare cEmp cursor for

		select empl_jefe, empl_codigo

		from Empleado 

		where empl_jefe = @empleado

		and empl_codigo>@empleado

		

		open cEmp

		fetch next from cEmp into @emp_jefe, @emp_codigo

		while @@FETCH_STATUS = 0

			begin

				set @cantidad = @cantidad + dbo.FN_CALCULAR_CANT_EMPLEADOS(@emp_codigo)

				fetch next from cEmp into @emp_jefe, @emp_codigo

			end

		close cEmp;

		deallocate cEmp;	

		return @cantidad;	

	end

GO



/* 
Hacer una función que dado un artículo y un depósito devuelva un string que indique el estado del depósito según el artículo.
Si la cantidad almacenada es menor al límite retornar "OCUPACION DEL DEPOSITO XX %" siendo XX el % de ocupación.
Si la cantidad almacenada es mayor o igual al límite retornar "DEPOSITO COMPLETO".
 */


 CREATE FUNCTION FN_DEPOSITOSxxx (@articulo CHAR(8), @depo CHAR(2))
RETURNS NVARCHAR(MAX)
AS
BEGIN
    DECLARE @cantidad INT, 
            @ocupacion NUMERIC(6,0), 
            @limite INT

    SELECT @cantidad = stoc_cantidad, 
           @limite = stoc_stock_maximo
    FROM STOCK
    WHERE stoc_producto = @articulo 
      AND stoc_deposito = @depo

    IF @cantidad < @limite
    BEGIN
        SET @ocupacion = (@cantidad * 100) / @limite
        RETURN 'OCUPACION DEL DEPOSITO ' + CAST(@ocupacion AS NVARCHAR(3)) + '%'
    END

    RETURN 'DEPOSITO COMPLETO'
END
GO



-- TRANSACCIONES: 
-- SI REALIZAMOS UNA SENTENCIA DML (INTER,UODATE, DELETE) y no escribiamos nada sobre en donde empezaba y donde terminada, toda esa linea seria una transaccion por lo que se iba a ejecutar atomicamente -> afecta a n filas, por lo que sucede en las n filas o se vuelve para atras.

-- si pongo ejec store procedure xxxxx y sigo sin aclarar donde empieza y termina, se ejecuta de forma atomica y se toma como una unica transaccion.

--PROCEDURES
CREATE PROCEDURE pr_alta_y_mody
(@cuit CHAR(13), @rSocial NVARCHAR(50)) AS
BEGIN
    MERGE INTO Clientes A -- si existe llo actualizo, si no existe lo creo.
    USING (
        SELECT @cuit cuit,
               @rSocial rsocial
    ) B
    ON (A.clie_cuitl = B.cuit)
    WHEN NOT MATCHED THEN
        INSERT VALUES (NULL, B.rsocial, B.cuit, NULL, GETDATE(), NULL)
    WHEN MATCHED THEN
        UPDATE SET A.clie_apellido_rs = B.rsocial;
END
GO

CREATE PROCEDURE pr_alta_usuario
(@usuario CHAR(8), @clave VARCHAR(50)) AS
INSERT INTO Usuarios
    (usuario, clave) 
VALUES
    (LOWER(@usuario), HASHBYTES('SHA2_256', @clave))
GO


CREATE PROCEDURE pr_calcula_interes
(@numeroCuenta CHAR(12)) AS
BEGIN
    DECLARE @interes NUMERIC(10,2)

    EXEC @interes = dbo.fx_calcula_interes @numeroCuenta

    IF @interes < 0.01
        RETURN 1

    INSERT INTO movimientos
        (mov_fecha, mov_monto, cue_id, tipo, mov_detalle)
    VALUES
        (GETDATE(), @interes, @numeroCuenta, 'Credito', 'Intereses ganados')

    UPDATE cuentas 
    SET cue_saldo = cue_saldo + @interes
    WHERE cue_numero = @numeroCuenta
END
GO



-- aBRIR Y CERRAR TRANSACCION

BEGIN TRANSACTION -- ABRIR TRS. AL ABRIR LA TRANSACCION SE VA A CERRAR EN TIEMPO DE EJECUCION PERO A NIVEL ESCRITURA DE CODIGO VA A HABER MAS DE UNA.

-- CERRAR PUEDE SER DE DOS MANERAS:

ROLLBACK TRANSACTION -- PEUDE ESTAR VARIAS VECES
COMMIT TRANSACTION -- DEBE ESTAR UNA UNICA VEZ. -> CONFIRMAR LA TRANSACCION


--SI HAY UN ERROR DE EJECUCION (NO CUMPLE EJECUCION, NO CUMPLE TRIGGER, POR EJEMPLO,)



CREATE PROCEDURE pr_transferencia
(@origen CHAR(12), @destino CHAR(12), @monto REAL, @retorno VARCHAR(5000) OUTPUT)
AS
BEGIN
    DECLARE @id_log NUMERIC(15,0)

    -- Código defensivo
    IF (@origen = @destino) OR (@origen IS NULL) OR (@destino IS NULL) OR (@monto <= 0)
    BEGIN
        SET @retorno = '1'
        RETURN
    END

    BEGIN TRANSACTION
        INSERT INTO Transferencias (cuen_origen, cuen_destino, monto, fecha, usuario, confirmado)
        VALUES (@origen, @destino, @monto, GETDATE(), CURRENT_USER, 'NO')
    COMMIT TRANSACTION

    BEGIN TRY
        BEGIN TRANSACTION
            SET @id_log = @@IDENTITY

            UPDATE cuentas 
            SET cue_saldo = cue_saldo + @monto
            WHERE cue_numero = @destino

            IF @@ROWCOUNT = 0
            BEGIN
                ROLLBACK TRANSACTION
                SET @retorno = '2'
                RETURN
            END

            UPDATE cuentas 
            SET cue_saldo = cue_saldo - @monto
            WHERE cue_numero = @origen

            IF @@ROWCOUNT = 0
            BEGIN
                ROLLBACK TRANSACTION
                SET @retorno = '3'
                RETURN
            END

            INSERT INTO movimientos
            VALUES (GETDATE(), @monto, @destino, 'Credito', 'Transferencia')

            INSERT INTO movimientos
            VALUES (GETDATE(), @monto, @origen, 'Debito', 'Transferencia')

            UPDATE Transferencias 
            SET confirmado = 'SI'
            WHERE idlog = @id_log

        COMMIT TRANSACTION
    END TRY

    BEGIN CATCH
        IF (SELECT COUNT(*) 
            FROM cuentas 
            WHERE cue_saldo - @monto > dbo.fx_calcula_descubierto(cue_numero)
              AND cue_numero = @origen) > 0
            SET @retorno = '4'
        ELSE
            SET @retorno = CAST(ERROR_NUMBER() AS VARCHAR) + ': ' + ERROR_MESSAGE()
        RETURN
    END CATCH

    SET @retorno = '0'
END
GO


/* 
3.
Cree el/los objetos de base de datos necesarios para corregir la tabla empleado en caso que sea necesario.
Se sabe que debería existir un único gerente general (debería ser el único empleado sin jefe).
Si detecta que hay más de un empleado sin jefe deberá elegir entre ellos el gerente general, el cual será seleccionado por mayor salario.
Si hay más de uno se seleccionará el de mayor antigüedad en la empresa.

Al finalizar la ejecución del objeto la tabla deberá cumplir con la regla de un único empleado sin jefe (el gerente general) y deberá retornar la cantidad de empleados que había sin jefe antes de la ejecución. */

/* 
Clase 21/10/2025: Niveles de aislamiento

Aislamiento quiere decir que si hay varias sesiones concurrentes que están trabajando en la base de datos, cada una debe poder trabajar en la base de datos sin que se obstaculicen entre sí. Para esto, se deben administrar los distintos recursos. 


Niveles de aislamiento: tenemos 4 niveles de aislamiento

Read uncommited
Read commited (default)
Repeat able read
Serializable 

Niveles de lectura:

Lectura sucia - Dirty read
Lectura repetible
Lectura fantasma


El orden en el que está puesto es el orden de bloqueo. El mas flexible es el 1 y el menos flexible es el 4, el que más bloqueos va a realizar. A medida que se va subiendo de nivel, se mantiene lo del anterior y le agrega nuevas funcionalidad de bloqueo o lectura por modificación de datos. 

La base que tiene todos los niveles de aislamiento es la siguiente. Suponiendo dos sesiones. Las sesión 1 comienza modificaciones (begin transaction) hasta (end transaction). Durante el begin y el end se actualizan datos, y puede finalizar o hacer un rollback. La sesión 2 con respecto a los datos que se están modificando, ¿que es lo que puede ver y que puede modificar? Dos sesiones no pueden modificar lo mismo a la vez. Si la sesión 1 modifica ciertos campos, no se puede modificar hasta que la 1 no termine. Si eso se quisiera, una de las sesiones tendría que terminar para que pueda entrar la otra. 
En principio la sesión 2 no va a tener error, sino que se va a quedar en espera hasta que finalice lo que se encuentra bloqueado. 

Con esto de espera (wait), se tendrá el parámetro de time out session, es decir, cuanto tiempo puede quedarse una sesión esperando sin hacer nada. Si se cae la session por fin del time out session límite, implica que la transacción que estaba abierta debe hacer un rollback, y recién ahí se ejecuta el time out porque no debe cambiar la consistencia y la integridad de los datos.

Las sesiones no van a estar trabajando todas con el mismo nivel de aislamiento necesariamente, se puede parametrizar a cada usuario para que vea con que nivel de aislamiento. Además, dentro de los permisos se puede definir si el usuario puede o no cambiar el nivel de aislamiento en cada sesión. 


Read uncommited:
La sesion abre la transacción y empieza a hacer modificaciones hasta el end. Si esta sesión tiene nivel de aislamiento read uncommited, va a poder leer todos los datos porque es leer lo no commiteado, es decir, lee un dato que después la sesión que lo originó, por más de que después se aplique un rollback o ono. A este tipo de lectura, se la llamara lectura sucia (dirty read). 
Read commited:

Es el que viene por default en la base de datos si no se modifica nada. Solo se pueden leer datos commiteados. Si una sesión lee en un select datos que está trabajando una sesión, queda en espera hasta que la otra sesión finalice. 
¿Existe posibilidad de deadlock/interbloqueo? 
Si. Ejemplo:

SESIÓN 1
 BEGIN TRANSACTION
 INSERTA REGISTROS
 UPDATE CLAVE 15
 LECTURA DE REGISTRO CLAVE 16
 COMMIT
SESIÓN 2
 BEGIN TRANSACTION
 INSERTA REGISTROS
 UPDATE CLAVE 16
 LECTURA CLAVE 15
 COMMIT


– NINGUNO HACE BLOQUEO POR LECTURA. SOLAMENTE BLOQUEAN LO QUE MODIFICAN. 

A partir del nivel 3, se empiezan a hacer bloqueos por lectura. 
Repeat able read:
Se tiene una sesión con una transacción y se hace un select. Por ejemplo:

SELECT NOMBRE, APELLIDO, MAIL, TELEFONO
FROM PERSONAS
WHERE IDPERSONA BETWEEN 1001 AND 2000;

Esto va a devolver un conjunto de n filas y 4 columnas. Se hace un bloqueo por lectura, para las x filas, nadie puede modificar el nombre. Para esas FILAS. Si se pueden insertar nuevos registros, se pueden modificar datos de los registros que no sean los que se están mostrando. 

Serializable:

Ejemplo:

SELECT CLAVE, VALOR
FROM PARAMETROS
WHERE CLAVE BETWEEN 1 AND 1000;

Solo puede leer datos confirmados, hace bloqueo por lecturas pero en serie lo que asegura es no pueden  devolver más filas de las que había. 
La lectura fantasma es el concepto de que cuando se vuelve a realizar un select, sin que se haya finalizado la transacción, aparezcan nuevos registros. 
Los cursores necesitan este tipo de lectura dado que llevan información a memoria y acá se empiezan a usar punteros internos entre registro.  Puede que no se lleve entero sino que se haga una paginación. Si insertamos los registros, puede dar un error en tiempo de ejecución conocido como snapshot too old. 


Suponiendo nivel de aislamiento read commited:

Si se trabaja con un usuario solo no habría inconveniente. Si entran dos casi en simultáneo, uno inserta el valor y empieza a ejecutar otras cosas sin commitear todavía. Viene el segundo, si tiene un nivel de aislamiento read commited, el select no se realiza. Al no realizarse, se queda en wait. Cuando confirma el primero recién puede insertar el segundo. Se empiezan a ejecutar en serie. 
Si trabajara con el read uncommited, realiza el insert y el segundo como lo lee, también realiza el insert tomando el siguiente. No le estaría dando la misma clave.


CREATE PROCEDURE PR_NIVEL_AISLAMIENTO (VALOR VARCHAR(15))
AS BEGIN
    BEGIN TRANSACTION
    DECLARE @TOTAL INT
    INSERT INTO PARAMETROS (CLAVE, VALOR)
    VALUES (SELECT MAX(CLAVE) + 1 FROM PARAMETROS, @VALOR)

    DML ................................

    SELECT @TOTAL = COUNT(*) FROM PARAMETROS

    COMMIT TRANSACTION
END



Clase 28/10/2025: Triggers

El triggers es un objeto de base de datos. Similar a un store procedure pero no necesita un execute sino que se ejecuta automaticamente por un evento.

Es una clase especial de procedimiento almacenado que se ejecuta automáticamente cuando un usuario intenta la instrucción especificada de modificación de datos en la tabla indicada. (INTERT, UPDATE, DELETE)


Están asociados directamente a una tabla -> la gran mayoria. Pueden existir por login, por logout.


No retornan valores.

Se definen también instancias de ejecución que indican el momento de ejecución del trigger que pueden ser AFTER o INSTEAD OF

Por ejemplo, el after sobre una tabla de facturas, primero se ingresa la factura y luego los bloques dei nsert del triggers.

Instead of reemplaza el evento original, es decir, si a una tabla de facturas le pongo un trigger, cuando hacemos un insert en vez de ejecutar lo que dice, ejecutara directo lo del trigger. Es decir, reemplaza el evento original por lo que tenga el trigger.

No tiene parámetro de entrada ni de salida. Se ejecutan automáticamente. Hay cierta flexibilidad que se pierde.

En general, los triggers van a ser instrucciones muy cortitas relacionadas con la integridad de los datos.


pura y exclusivamente de sql server -< se ejecuta una unica vez por el total de los registros.

Sintaxis
CREATE TRIGGER nombre ON table | view
 FOR | AFTER | INSTEAD OF [ INSERT ] [ , ] [ UPDATE ] [ , ] [ DELETE ]
 AS
 sql_statement [ ...n ]
Dentro del trigger se puede, en el cuerpo, se puede poner lo mismo que en funciones y en procedure. Otra cosa que se puede hacer, es el uso de transacciones.

Dentro de un trigger, si la transacción estaba abierta, la puedo rollbackear sin begin. Si pudiera un begin, enttrariamos en el concepto de transacciones aliadas, es decir, una transacción adentro de otra. Puede aplicarse un rollback pero solo para ese pedazo. La otra transacción seguira abierta por mas de que el trigger haga un rollback.


EJERCICIO:
PARAMETROS
 Clave
 Valor
Sabiendo que la tabla está vacía, enumerar en qué orden ocurren las secuencias con cada uno de los distintos niveles de aislamiento y cuál es el resultado de la consulta.

SESIÓN 1
BEGIN TRANSACTION


INSERT INTO parametros VALUES (1, 15)




INSERT INTO parametros VALUES (3, 20)


COMMIT TRANSACTION




BEGIN TRANSACTION


SELECT * FROM parametros






UPDATE parametros SET valor = 2 WHERE clave = 1


COMMIT TRANSACTION





SESIÓN 2
BEGIN TRANSACTION




SELECT * FROM parametros




COMMIT TRANSACTION


BEGIN TRANSACTION


BEGIN TRANSACTION




INSERT INTO parametros VALUES (2, 18)


UPDATE parametros SET valor = 4 WHERE clave = 1




COMMIT TRANSACTION





Consulta final:
 SELECT valor FROM parámetros WHERE clave = 1

 */

 -- TRIGGERS

 -- ejemplo 1: 

 -- validacion basica que no puedo poner en constrain. Sobre la tabla de clientes, despues de un after update, quiero validar que la fecha de alta de cliente no pueda ser validada.

CREATE TRIGGER tr_clientes_validacion
ON clientes
AFTER UPDATE
AS
BEGIN
    IF UPDATE (clie_alta)
        IF (SELECT COUNT(*) FROM DELETED
            WHERE clie_alta IS NOT NULL) > 0
            ROLLBACK TRANSACTION
END
GO


-- ejemplo 2:
-- Momento after -> inster update 
-- Se hace una validacion que valida la duplicidad de un campo o de dos campos. ¿por que no se hace con unique? porque acepta nulos. Entonces, si tengo por ejemplo que el dni no puede aceptar duplicados pero tengo un monton de datos que no tienen dni, estan nulos, no puede usarse una constrain de break.



CREATE TRIGGER tr_sucursales_validacion
ON sucursales
AFTER INSERT, UPDATE
AS
BEGIN
    IF EXISTS (
        SELECT 1
        FROM sucursales S
        WHERE sucu_num IS NOT NULL
        AND EXISTS (
            SELECT 1 FROM INSERTED I
            WHERE S.banc_codigo = I.banc_codigo 
              AND S.sucu_num = I.sucu_num
        )
        GROUP BY banc_codigo, sucu_num
        HAVING COUNT(*) > 1
    )
        ROLLBACK TRANSACTION
END
GO


-- ejemplo 3

CREATE TRIGGER tr_cuentas_validacion
ON cuentas
AFTER UPDATE
AS
BEGIN
    IF EXISTS (SELECT 1 FROM INSERTED I INNER JOIN DELETED D ON I.cue_numero = D.cue_numero
               WHERE I.cue_saldo < dbo.fx_calcula_descubierto(I.cue_numero)
                 AND I.cue_saldo < D.cue_saldo)
        ROLLBACK TRANSACTION
END
GO


-- ejemplo 4: trigger en cascada

CREATE TRIGGER tr_bancos_aft_upd
ON bancos
AFTER UPDATE
AS
BEGIN
    UPDATE sucursales 
    SET sucu_estado = 0
    WHERE sucu_estado = 1 
      AND banc_codigo IN (SELECT banc_codigo FROM INSERTED WHERE banc_estado = 0)
END
GO


-- ejemplo intead of

DELETE FROM CUETNAS WHERE ........

CREATE TRIGGER tr_cuentas_iof_del
ON cuentas
INSTEAD OF DELETE
AS
BEGIN
    DELETE FROM movimientos
    WHERE cue_id IN (SELECT cue_numero FROM DELETED)

    DELETE FROM cuentas
    WHERE cue_numero IN (SELECT cue_numero FROM DELETED)
END
GO


-- ejemplo

CREATE TRIGGER tr_bancos_iof_ins
ON bancos
INSTEAD OF INSERT
AS
BEGIN
    INSERT INTO bancos (banc_codigo, banc_cuit, banc_nom, banc_estado)
    SELECT banc_codigo, banc_cuit, UPPER(banc_nom), 1 FROM INSERTED
END
GO


-- triger para vista


CREATE TRIGGER tr_vwsuc_iof_ins
ON vw_sucursales_bancos
INSTEAD OF INSERT
AS
BEGIN
    INSERT INTO bancos (banc_codigo, banc_cuit, banc_nom)
    SELECT DISTINCT banc_codigo, banc_cuit, banc_nom FROM INSERTED I
    WHERE NOT EXISTS
        (SELECT 1 FROM bancos B WHERE B.banc_codigo = I.banc_codigo)

    INSERT INTO sucursales
        (sucu_id, banc_codigo, sucu_dir, sucu_num, sucu_estado)
    SELECT sucu_id, banc_codigo, sucu_dir, sucu_num, 1 FROM INSERTED
END
GO


/* 9. Crear el/los objetos de base de datos que ante alguna modificación de un ítem de factura de un artículo con composición realice el movimiento de sus correspondientes componentes. */

-- a medida que facturo, manejar el descuento de stock

-- Ejercicio 9
-- Ejercicio 9
CREATE TRIGGER ej9 ON ITEM_FACTURA FOR UPDATE
AS
BEGIN
    DECLARE @COMPONENTE char(8), @CANTIDAD decimal(12,2)

    DECLARE cursorComponentes CURSOR FOR
    SELECT c.comp_componente, (i.item_cantidad - d.item_cantidad) * c.comp_cantidad
    FROM Composicion c
    INNER JOIN inserted i ON c.comp_producto = i.item_producto
    INNER JOIN deleted d ON d.item_producto = i.item_producto 
        AND d.item_tipo = i.item_tipo 
        AND d.item_sucursal = i.item_sucursal 
        AND d.item_numero = i.item_numero
    WHERE i.item_cantidad > d.item_cantidad

    OPEN cursorComponentes
    FETCH NEXT FROM cursorComponentes
    INTO @COMPONENTE, @CANTIDAD
    WHILE @@FETCH_STATUS = 0
    BEGIN
        UPDATE STOCK 
        SET stoc_cantidad = stoc_cantidad - @CANTIDAD
        WHERE stoc_producto = @COMPONENTE 
          AND stoc_deposito = (
                SELECT TOP 1 stoc_deposito 
                FROM STOCK 
                WHERE stoc_producto = @COMPONENTE 
                ORDER BY stoc_cantidad DESC
          )

        FETCH NEXT FROM cursorComponentes
        INTO @COMPONENTE, @CANTIDAD
    END

    CLOSE cursorComponentes
    DEALLOCATE cursorComponentes
END






/* 
10. Crear el/los objetos de base de datos que ante el intento de borrar un artículo verifique que no exista stock y si es así lo borre en caso contrario que emita un mensaje de error.
 */

 -- 

-- Ejercicio 10

CREATE TRIGGER tr_ejercicio10
ON Producto
INSTEAD OF DELETE
AS
BEGIN
    -- Verifica si hay stock de esos productos en algun deposito
    IF EXISTS (SELECT 1 FROM stock s WHERE s.stoc_producto IN (SELECT d.prod_codigo FROM DELETED d)
        AND ISNULL(s.stoc_cantidad,0) != 0)
    BEGIN
        ROLLBACK TRANSACTION
        RETURN
    END

    -- REALIZA BORRADO EN CASCADA
    DELETE STOCK WHERE stoc_producto IN (SELECT prod_codigo FROM DELETED)
    -- REPLICA EVENTO ORIGINAL
    DELETE PRODUCTO WHERE prod_codigo IN (SELECT prod_codigo FROM DELETED)
END
GO



/*  12. Cree el/los objetos de base de datos necesarios para que nunca un producto pueda ser compuesto por sí mismo. Se sabe que en la actualidad dicha regla se cumple y que la base de datos es accedida por n aplicaciones de diferentes tipos y tecnologías. No se conoce la cantidad de niveles de composición existentes. */

-- Ejercicio 12
CREATE TRIGGER ejercicio12
ON Composicion
AFTER INSERT, UPDATE
AS 
BEGIN
    IF UPDATE(comp_producto) OR UPDATE(comp_componente)
    BEGIN
        DECLARE @cantidad INT = 1
        DECLARE @nivel INT = 0

        CREATE TABLE #tr_composicion (
            componente CHAR(8),
            nivel INT
        )

        IF EXISTS (SELECT 1 FROM inserted WHERE comp_producto = comp_componente)
        BEGIN
            ROLLBACK TRANSACTION
            RETURN
        END

        INSERT INTO #tr_composicion
        SELECT comp_componente, @nivel
        FROM inserted

        WHILE @cantidad > 0
        BEGIN
            INSERT INTO #tr_composicion
            SELECT comp_componente, @nivel + 1
            FROM Composicion c 
            INNER JOIN #tr_composicion t ON t.componente = c.comp_producto
            WHERE t.nivel = @nivel

            SET @cantidad = @@ROWCOUNT
            SET @nivel = @nivel + 1
        END -- WHILE

        IF EXISTS (
            SELECT 1 
            FROM inserted i 
            INNER JOIN #tr_composicion t 
            ON i.comp_producto = t.componente
        )
        BEGIN
            ROLLBACK TRANSACTION
            RETURN
        END
    END -- IF PPAL
END -- TRIGGER
GO



/* 1. Hacer una función que dado un artículo y un deposito devuelva un string que
indique el estado del depósito según el artículo. Si la cantidad almacenada es
menor al límite retornar “OCUPACION DEL DEPOSITO XX %” siendo XX el
% de ocupación. Si la cantidad almacenada es mayor o igual al límite retornar
“DEPOSITO COMPLETO”. */

CREATE FUNCTION ejercicio1 (@art CHAR(8), @depo CHAR(2))
RETURNS VARCHAR(50)
AS
BEGIN
    DECLARE @resultado DECIMAL(12,2);

    SELECT @resultado = 
        CASE 
            WHEN s.stoc_stock_maximo = 0 OR s.stoc_stock_maximo IS NULL THEN 0
            ELSE (s.stoc_cantidad * 100.0) / s.stoc_stock_maximo
        END
    FROM Stock s
    WHERE s.stoc_producto = @art 
      AND s.stoc_deposito = @depo;

    RETURN 
        CASE 
            WHEN @resultado < 100 
                THEN ('OCUPACION DEL DEPOSITO ' + CONVERT(VARCHAR(10), @resultado) + ' %')
            ELSE 
                'DEPOSITO COMPLETO'
        END;
END;
GO


/* 2. Realizar una función que dado un artículo y una fecha, retorne el stock que
existía a esa fecha */

CREATE FUNCTION ejercicio2 (
    @art VARCHAR(8),
    @date DATETIME
)
RETURNS DECIMAL(12,2)
AS
BEGIN 
    RETURN 
        (
            ISNULL(
                (SELECT SUM(s.stoc_cantidad)
                 FROM Stock s 
                 WHERE s.stoc_producto = @art), 0
            )
            +
            ISNULL(
                (SELECT SUM(i.item_cantidad)
                 FROM Item_Factura i 
                 JOIN Factura f
                   ON f.fact_tipo = i.item_tipo 
                  AND f.fact_sucursal = i.item_sucursal 
                  AND f.fact_numero = i.item_numero
                 WHERE i.item_producto = @art 
                   AND f.fact_fecha <= @date), 0
            )
        );
END;
GO


CREATE FUNCTION ejercicio2 (
    @art VARCHAR(8),
    @fecha DATETIME
)
RETURNS DECIMAL(12,2)
AS
BEGIN 
    DECLARE @stock_actual DECIMAL(12,2);
    DECLARE @ventas_posteriores DECIMAL(12,2);

    -- Stock actual del producto (último estado)
    SELECT @stock_actual = ISNULL(SUM(stoc_cantidad), 0)
    FROM Stock
    WHERE stoc_producto = @art;

    -- Ventas posteriores a la fecha (las que aún no habían ocurrido en esa fecha)
    SELECT @ventas_posteriores = ISNULL(SUM(i.item_cantidad), 0)
    FROM Item_Factura i
    JOIN Factura f
        ON f.fact_tipo = i.item_tipo
       AND f.fact_sucursal = i.item_sucursal
       AND f.fact_numero = i.item_numero
    WHERE i.item_producto = @art
      AND f.fact_fecha > @fecha;

    -- El stock a la fecha sería: el stock actual + lo que se vendió después (aún no descontado)
    RETURN @stock_actual + @ventas_posteriores;
END;
GO


SELECT dbo.ejercicio1('00000030', '00') AS EstadoDeposito;


SELECT * FROM Stock;

/* 3. Cree el/los objetos de base de datos necesarios para corregir la tabla empleado
en caso que sea necesario. Se sabe que debería existir un único gerente general
(debería ser el único empleado sin jefe). Si detecta que hay más de un empleado
sin jefe deberá elegir entre ellos el gerente general, el cual será seleccionado por
mayor salario. Si hay más de uno se seleccionara el de mayor antigüedad en la
empresa. Al finalizar la ejecución del objeto la tabla deberá cumplir con la regla
de un único empleado sin jefe (el gerente general) y deberá retornar la cantidad
de empleados que había sin jefe antes de la ejecución */

GO
CREATE PROCEDURE gerente_general
AS
BEGIN
    DECLARE @gerente_general NUMERIC(6,0);
    DECLARE @MODIF INT;

    SELECT TOP 1 @gerente_general = e.empl_codigo
    FROM Empleado e
    WHERE e.empl_jefe IS NULL
    ORDER BY e.empl_salario DESC, e.empl_ingreso ASC;

    SELECT @MODIF = COUNT(*)
    FROM Empleado 
    WHERE empl_jefe IS NULL AND empl_codigo <> @gerente_general;

    IF @MODIF > 0
    BEGIN
        UPDATE Empleado
        SET empl_jefe = @gerente_general
        WHERE empl_jefe IS NULL AND empl_codigo <> @gerente_general;
    END;

    RETURN @MODIF;
END;
GO

/* 4. Cree el/los objetos de base de datos necesarios para actualizar la columna de
empleado empl_comision con la sumatoria del total de lo vendido por ese empleado a lo largo del último año. Se deberá retornar el código del vendedor
que más vendió (en monto) a lo largo del último año. */

CREATE PROCEDURE ej4
AS
BEGIN 
        DECLARE @EmplMasVentas numeric(6,0);

        UPDATE Empleado
            SET empl_comision = 
                                (
                                    SELECT ISNULL(SUM(f.fact_total),0)
                                    FROM Factura f 
                                    WHERE f.fact_vendedor = empl_codigo
                                    AND YEAR(f.fact_fecha) = YEAR(GETDATE())
                                )
       SELECT @EmplMasVentas = 
                                (
                                    SELECT TOP 1 e.empl_codigo 
                                    FROM Empleado e 
                                    ORDER BY e.empl_comision DESC
                                )

RETURN @EmplMasVentas     
END;
GO


ALTER PROC Ejercicio4 (@EmplQueMasVendio numeric(6,0) OUTPUT)
AS
BEGIN

UPDATE Empleado Set empl_comision = (
										SELECT SUM(F.fact_total)
										FROM Factura F
												WHERE YEAR(fact_fecha) = (
																			SELECT TOP 1 YEAR(fact_fecha)
																			FROM Factura
																			ORDER BY fact_fecha DESC
																			)
													AND F.fact_vendedor = empl_codigo 
									)

set @EmplQueMasVendio = (SELECT TOP 1 empl_codigo
						   FROM Empleado
						   ORDER BY empl_comision DESC)
RETURN
END
GO

SELECT * FROM Empleado



/* 5. Realizar un procedimiento que complete con los datos existentes en el modelo
provisto la tabla de hechos denominada Fact_table tiene las siguiente definición:
        Create table Fact_table
        ( anio char(4),
        mes char(2),
        familia char(3),
        rubro char(4),
        zona char(3),
        cliente char(6),
        producto char(8),
        cantidad decimal(12,2),
        monto decimal(12,2)
        )
        Alter table Fact_table
        Add constraint primary key(anio,mes,familia,rubro,zona,cliente,producto) 
*/



IF OBJECT_ID('Fact_table','U') IS NOT NULL 
DROP TABLE Fact_table
GO
Create table Fact_table
(
anio char(4) NOT NULL, --YEAR(fact_fecha)
mes char(2) NOT NULL, --RIGHT('0' + convert(varchar(2),MONTH(fact_fecha)),2)
familia char(3) NOT NULL,--prod_familia
rubro char(4) NOT NULL,--prod_rubro
zona char(3) NOT NULL,--depa_zona
cliente char(6) NOT NULL,--fact_cliente
producto char(8) NOT NULL,--item_producto
cantidad decimal(12,2) NOT NULL,--item_cantidad
monto decimal(12,2)--asumo que es item_precio debido a que es por cada producto, 
				   --asumo tambien que el precio ya esta determinado por total y no por unidad (no debe multiplicarse por cantidad)
)
Alter table Fact_table
Add constraint pk_Fact_table_ID primary key(anio,mes,familia,rubro,zona,cliente,producto)
GO

IF OBJECT_ID('Ejercicio5','P') IS NOT NULL
DROP PROCEDURE Ejercicio5
GO

GO 
CREATE PROCEDURE Ejercicio5
AS
BEGIN
    INSERT INTO Fact_table (anio, mes, familia, rubro, zona, cliente, producto, cantidad, monto)
    SELECT 
        YEAR(F.fact_fecha) AS anio,
        RIGHT('0' + CONVERT(VARCHAR(2), MONTH(F.fact_fecha)), 2) AS mes,
        P.prod_familia,
        P.prod_rubro,
        D.depa_zona,
        F.fact_cliente,
        P.prod_codigo,
        SUM(I.item_cantidad) AS cantidad,
        SUM(I.item_precio) AS monto
    FROM Factura F
        INNER JOIN Item_Factura I 
            ON I.item_tipo = F.fact_tipo 
           AND I.item_sucursal = F.fact_sucursal 
           AND I.item_numero = F.fact_numero
        INNER JOIN Producto P 
            ON P.prod_codigo = I.item_producto
        INNER JOIN Empleado E 
            ON E.empl_codigo = F.fact_vendedor
        INNER JOIN Departamento D 
            ON D.depa_codigo = E.empl_departamento
    GROUP BY 
        YEAR(F.fact_fecha),
        RIGHT('0' + CONVERT(VARCHAR(2), MONTH(F.fact_fecha)), 2),
        P.prod_familia,
        P.prod_rubro,
        D.depa_zona,
        F.fact_cliente,
        P.prod_codigo
END
GO


/* 6. Realizar un procedimiento que si en alguna factura se facturaron componentes
que conforman un combo determinado (o sea que juntos componen otro
producto de mayor nivel), en cuyo caso deberá reemplazar las filas 
correspondientes a dichos productos por una sola fila con el producto que
componen con la cantidad de dicho producto que corresponda. */

CREATE PROCEDURE pr_ejercicio6 AS 

BEGIN
	DECLARE @tipo char(1), @sucursal char(4), @numero CHAR(8), @producto CHAR(8)
	DECLARE c_compuesto CURSOR FOR 
	SELECT c.comp_producto, i.item_tipo, i.item_sucursal, i.item_numero FROM Composicion c
	INNER JOIN Item_Factura i ON c.comp_componente = i.item_producto
	WHERE i.item_cantidad = c.comp_cantidad  
	GROUP BY c.comp_producto, i.item_tipo, i.item_sucursal, i.item_numero  
	HAVING COUNT(*) = (SELECT COUNT(*) from Composicion c2 where c.comp_producto = c2.comp_producto)

	CREATE TABLE #insert_item(
	tempo_tipo CHAR(1),
	tempo_sucursal CHAR(4),
	tempo_numero CHAR(8),
	tempo_compuesto CHAR(8)
	)

	CREATE TABLE #delete_item(
	tempo_tipo CHAR(1),
	tempo_sucursal CHAR(4),
	tempo_numero CHAR(8),
	tempo_componente CHAR(8)
	)

OPEN c_compuesto
	FETCH NEXT FROM c_compuesto INTO @producto, @tipo, @sucursal, @numero
	WHILE (@@FETCH_STATUS = 0)

	BEGIN
	   INSERT INTO #insert_item VALUES (@tipo, @sucursal, @numero, @producto)
	   INSERT INTO #delete_item  
	   SELECT @tipo, @sucursal, @numero, comp_componente 
	   FROM composicion where comp_producto = @producto

		FETCH NEXT FROM c_compuesto INTO @producto, @tipo, @sucursal, @numero
	END

	CLOSE c_compuesto

	DEALLOCATE c_compuesto

	BEGIN TRANSACTION
	insert item_factura
	SELECT tempo_tipo, tempo_sucursal, tempo_numero, tempo_compuesto,1,p.prod_precio 
	FROM #insert_item if2 INNER JOIN Producto p ON if2.tempo_compuesto = p.prod_codigo 
	delete item_factura where 
	item_tipo+item_sucursal+item_numero+item_producto IN (select 
	tempo_tipo+tempo_sucursal+tempo_numero+tempo_componente from #delete_item)
	COMMIT TRANSACTION
END
GO

/* 
7. Hacer un procedimiento que dadas dos fechas complete la tabla Ventas. Debe
insertar una línea por cada artículo con los movimientos de stock generados por
las ventas entre esas fechas. La tabla se encuentra creada y vacía.

VENTAS
Código Detalle Cant. Mov. Precio de
Venta
Renglón Ganancia
Código
del
articulo
Detalle
del
articul
o
Cantidad de
movimientos de
ventas (Item
factura)
Precio
promedi
o de
venta
Nro. de línea de
la tabla
Precio de Venta
– Cantidad *
Costo Actual
*/



CREATE PROCEDURE ej7 (@inicio date, @fin date)
AS
BEGIN 

    DECLARE @Cod  char(8), @Det char(50), @Cant decimal(12,2),
    @Precio decimal(12,2), @Renglon int = 0, @Ganancia decimal(12,2)
    DECLARE art_total CURSOR
        FOR 
            SELECT 
                p.prod_codigo,
                p.prod_detalle,
                SUM(item_cantidad),
                AVG(item_precio),
                SUM(item_precio * - item_cantidad*prod_precio)
            FROM Producto p 
                JOIN Item_Factura ON 
                    p.prod_codigo = item_producto
                JOIN Factura ON 
                    fact_tipo = item_tipo AND 
                    fact_sucursal = item_sucursal AND 
                    fact_numero = item_numero
            WHERE fact_fecha BETWEEN @inicio AND @fin 
            GROUP BY p.prod_codigo, p.prod_detalle

    OPEN art_total 
    FETCH NEXT FROM art_total 
    INTO @Cod, @Det, @Cant, @Precio, @Ganancia
    WHILE @@FETCH_STATUS = 0
    BEGIN
    SET @Renglon = @Renglon + 1;
    INSERT INTO Ven  tas
        VALUES(@Cod,@Det,@Cant,@Precio,@Renglon,@Ganancia)

            FETCH NEXT FROM art_total 
            INTO @Cod, @Det, @Cant, @Precio, @Ganancia

    END
    CLOSE art_total
    DEALLOCATE art_total
END
GO

/* 8. Realizar un procedimiento que complete la tabla Diferencias de precios, para los
productos facturados que tengan composición y en los cuales el precio de
facturación sea diferente al precio del cálculo de los precios unitarios por
cantidad de sus componentes, se aclara que un producto que compone a otro,
también puede estar compuesto por otros y así sucesivamente, la tabla se debe
crear y está formada por las siguientes columnas: */

CREATE OR ALTER PROCEDURE ej8
AS
BEGIN
    DECLARE 
        @Cod CHAR(8),
        @Det CHAR(50),
        @PrecioFact DECIMAL(12,2),
        @PrecioGen DECIMAL(12,2),
        @Dif DECIMAL(12,2);

    -- Cursor de productos compuestos facturados
    DECLARE cursor_comp CURSOR FOR
        SELECT DISTINCT 
            p.prod_codigo,
            p.prod_detalle,
            AVG(i.item_precio) AS precio_facturado
        FROM Producto p
            JOIN Composicion c ON p.prod_codigo = c.comp_producto
            JOIN Item_Factura i ON i.item_producto = p.prod_codigo
            JOIN Factura f ON f.fact_tipo = i.item_tipo
                          AND f.fact_sucursal = i.item_sucursal
                          AND f.fact_numero = i.item_numero
        GROUP BY p.prod_codigo, p.prod_detalle;

    OPEN cursor_comp;
    FETCH NEXT FROM cursor_comp INTO @Cod, @Det, @PrecioFact;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        -- Calcular precio generado: suma de (precio de cada componente * cantidad)
        SELECT @PrecioGen = SUM(p2.prod_precio * c.comp_cantidad)
        FROM Composicion c
            JOIN Producto p2 ON c.comp_componente = p2.prod_codigo
        WHERE c.comp_producto = @Cod;

        -- Si alguno de los componentes también es compuesto,
        -- se podría extender recursivamente con un WHILE o CTE,
        -- pero para simplificar tomamos solo un nivel.

        -- Calcular diferencia
        SET @Dif = ISNULL(@PrecioFact - @PrecioGen, 0);

        IF @Dif <> 0
        BEGIN
            INSERT INTO Diferencias_Precios (prod_codigo, prod_detalle, precio_facturado, precio_calculado, diferencia)
            VALUES (@Cod, @Det, @PrecioFact, @PrecioGen, @Dif);
        END;

        FETCH NEXT FROM cursor_comp INTO @Cod, @Det, @PrecioFact;
    END;

    CLOSE cursor_comp;
    DEALLOCATE cursor_comp;
END;
GO


IF OBJECT_ID('Diferencias','U') IS NOT NULL 
    DROP TABLE Diferencias;
GO

CREATE TABLE Diferencias
(
    dif_codigo CHAR(8) NULL,
    dif_detalle CHAR(50) NULL,
    dif_cantidad INT NULL,
    dif_precio_generado DECIMAL(12,2) NULL,
    dif_precio_facturado DECIMAL(12,2) NULL
);
GO

IF OBJECT_ID('Ejercicio8','P') IS NOT NULL
    DROP PROCEDURE Ejercicio8;
GO

CREATE PROCEDURE Ejercicio8
AS
BEGIN
    DECLARE 
        @codigo CHAR(8),
        @detalle CHAR(50),
        @cantidad INT,
        @precio_generado DECIMAL(12,2),
        @precio_facturado DECIMAL(12,2);

    DECLARE cursor_diferencia CURSOR FOR
        SELECT 
            I.item_producto,
            P.prod_detalle,
            (SELECT COUNT(*) 
             FROM Composicion C 
             WHERE C.comp_producto = I.item_producto) AS cantidad_componentes,
            (SELECT SUM(P2.prod_precio * C.comp_cantidad)
             FROM Producto P2 
             JOIN Composicion C ON C.comp_componente = P2.prod_codigo
             WHERE C.comp_producto = I.item_producto) AS precio_generado,
            SUM(I.item_precio * I.item_cantidad) AS precio_facturado
        FROM Producto P
            JOIN Item_Factura I ON I.item_producto = P.prod_codigo
        WHERE I.item_producto IN (SELECT comp_producto FROM Composicion)
        GROUP BY I.item_producto, P.prod_detalle
        HAVING 
            SUM(I.item_precio * I.item_cantidad) <>
            (SELECT SUM(P2.prod_precio * C.comp_cantidad)
             FROM Producto P2 
             JOIN Composicion C ON C.comp_componente = P2.prod_codigo
             WHERE C.comp_producto = I.item_producto);

    OPEN cursor_diferencia;
    FETCH NEXT FROM cursor_diferencia 
    INTO @codigo, @detalle, @cantidad, @precio_generado, @precio_facturado;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        INSERT INTO Diferencias
        VALUES (@codigo, @detalle, @cantidad, @precio_generado, @precio_facturado);

        FETCH NEXT FROM cursor_diferencia 
        INTO @codigo, @detalle, @cantidad, @precio_generado, @precio_facturado;
    END

    CLOSE cursor_diferencia;
    DEALLOCATE cursor_diferencia;
END;
GO

-- Ejecutar
EXEC Ejercicio8;

-- Ver resultados
SELECT * FROM Diferencias;
GO



/* 9. Crear el/los objetos de base de datos que ante alguna modificación de un ítem de
factura de un artículo con composición realice el movimiento de sus
correspondientes componentes. */


CREATE TRIGGER ej9 ON ITEM_FACTURA FOR UPDATE
AS
BEGIN
    DECLARE @COMPONENTE char(8), @CANTIDAD decimal(12,2)

    DECLARE cursorComponentes CURSOR FOR
    SELECT c.comp_componente, (i.item_cantidad - d.item_cantidad) * c.comp_cantidad
    FROM Composicion c
    INNER JOIN inserted i ON c.comp_producto = i.item_producto
    INNER JOIN deleted d ON d.item_producto = i.item_producto 
        AND d.item_tipo = i.item_tipo 
        AND d.item_sucursal = i.item_sucursal 
        AND d.item_numero = i.item_numero
    WHERE i.item_cantidad > d.item_cantidad

    OPEN cursorComponentes
    FETCH NEXT FROM cursorComponentes
    INTO @COMPONENTE, @CANTIDAD
    WHILE @@FETCH_STATUS = 0
    BEGIN
        UPDATE STOCK 
        SET stoc_cantidad = stoc_cantidad - @CANTIDAD
        WHERE stoc_producto = @COMPONENTE 
          AND stoc_deposito = (
                SELECT TOP 1 stoc_deposito 
                FROM STOCK 
                WHERE stoc_producto = @COMPONENTE 
                ORDER BY stoc_cantidad DESC
          )

        FETCH NEXT FROM cursorComponentes
        INTO @COMPONENTE, @CANTIDAD
    END

    CLOSE cursorComponentes
    DEALLOCATE cursorComponentes
END
go


/* 10. Crear el/los objetos de base de datos que ante el intento de borrar un artículo
verifique que no exista stock y si es así lo borre en caso contrario que emita un
mensaje de error. */

-- V1


CREATE TRIGGER tr_ejercicio10
ON Producto
INSTEAD OF DELETE
AS
BEGIN
    -- Verifica si hay stock de esos productos en algun deposito
    IF EXISTS (SELECT 1 FROM stock s WHERE s.stoc_producto IN (SELECT d.prod_codigo FROM DELETED d)
        AND ISNULL(s.stoc_cantidad,0) != 0)
    BEGIN
        ROLLBACK TRANSACTION
        RETURN
    END

    -- REALIZA BORRADO EN CASCADA
    DELETE STOCK WHERE stoc_producto IN (SELECT prod_codigo FROM DELETED)
    -- REPLICA EVENTO ORIGINAL
    DELETE PRODUCTO WHERE prod_codigo IN (SELECT prod_codigo FROM DELETED)
END
GO


/* 11. Cree el/los objetos de base de datos necesarios para que dado un código de
empleado se retorne la cantidad de empleados que este tiene a su cargo (directa o
indirectamente). Solo contar aquellos empleados (directos o indirectos) que
tengan un código mayor que su jefe directo. */

CREATE FUNCTION dbo.Ejercicio11v4 (@Jefe numeric(6,0))
RETURNS int

AS
BEGIN
	DECLARE @CantEmplACargo int = 0
	DECLARE @JefeAux numeric(6,0) = @Jefe
	DECLARE @CodEmplAux numeric(6,0)
	

	IF NOT EXISTS (SELECT * FROM EMPLEADO WHERE empl_jefe = @Jefe)
	BEGIN
		RETURN @CantEmplACargo
	END

	SET @CantEmplACargo = (
							SELECT COUNT(*)
							FROM Empleado
							WHERE empl_jefe = @Jefe AND empl_codigo > @Jefe)

	DECLARE cursor_empleado CURSOR FOR SELECT E.empl_codigo
										FROM Empleado E
										WHERE empl_jefe = @Jefe
	OPEN cursor_empleado
	FETCH NEXT from cursor_empleado
	INTO @JefeAux
	WHILE @@FETCH_STATUS = 0
	BEGIN
		SET @CantEmplACargo = @CantEmplACargo + dbo.Ejercicio11v4(@JefeAux)
			
	FETCH NEXT from cursor_empleado
	INTO @JefeAux
	END
	CLOSE cursor_empleado
	DEALLOCATE cursor_empleado

	RETURN @CantEmplACargo
END
GO


CREATE FUNCTION dbo.Ejercicio11_final (@Jefe NUMERIC(6,0))
RETURNS INT
AS
BEGIN
    DECLARE @Cant INT = 0;
    DECLARE @Sub NUMERIC(6,0);

    -- Caso base: no tiene empleados a cargo
    IF NOT EXISTS (SELECT 1 FROM Empleado WHERE empl_jefe = @Jefe)
        RETURN @Cant;

    -- Contar los empleados directos válidos (código mayor que su jefe)
    SET @Cant = (
        SELECT COUNT(*) 
        FROM Empleado 
        WHERE empl_jefe = @Jefe 
          AND empl_codigo > @Jefe
    );

    -- Recorrer los subordinados y sumar los indirectos
    DECLARE c CURSOR FOR
        SELECT empl_codigo 
        FROM Empleado 
        WHERE empl_jefe = @Jefe;

    OPEN c;
    FETCH NEXT FROM c INTO @Sub;

    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Cant = @Cant + dbo.Ejercicio11_final(@Sub);
        FETCH NEXT FROM c INTO @Sub;
    END;

    CLOSE c;
    DEALLOCATE c;

    RETURN @Cant;
END;
GO

/* 12. Cree el/los objetos de base de datos necesarios para que nunca un producto
pueda ser compuesto por sí mismo. Se sabe que en la actualidad dicha regla se
cumple y que la base de datos es accedida por n aplicaciones de diferentes tipos
y tecnologías. No se conoce la cantidad de niveles de composición existentes. */

-- Ejercicio 12

CREATE TRIGGER ejercicio12
ON Composicion
AFTER INSERT, UPDATE
AS
BEGIN
    IF UPDATE(comp_producto) OR UPDATE(comp_componente)
    BEGIN
        DECLARE @cantidad INT = 1
        DECLARE @nivel INT = 0

        CREATE TABLE #tr_composicion (
            componente CHAR(8),
            nivel INT
        )

        IF EXISTS (SELECT 1 FROM inserted WHERE comp_producto = comp_componente)
        BEGIN
            ROLLBACK TRANSACTION
            RETURN
        END

        INSERT INTO #tr_composicion
        SELECT comp_componente, @nivel
        FROM inserted

        WHILE @cantidad > 0
        BEGIN
            INSERT INTO #tr_composicion
            SELECT comp_componente, @nivel + 1
            FROM Composicion c 
            INNER JOIN #tr_composicion t ON t.componente = c.comp_producto
            WHERE t.nivel = @nivel

            SET @cantidad = @@ROWCOUNT
            SET @nivel = @nivel + 1
        END -- WHILE

        IF EXISTS (
            SELECT 1 
            FROM inserted i 
            INNER JOIN #tr_composicion t 
            ON i.comp_producto = t.componente
        )
        BEGIN
            ROLLBACK TRANSACTION
            RETURN
        END
    END -- IF PPAL
END -- TRIGGER


/* 13. Cree el/los objetos de base de datos necesarios para implantar la siguiente regla “Ningún jefe puede tener un salario mayor al 20% de las suma de los salarios de sus empleados totales (directos + indirectos)”. Se sabe que en la actualidad dicha regla se cumple y que la base de datos es accedida por n aplicaciones de diferentes tipos y tecnologías */

IF OBJECT_ID('dbo.fn_SueldoEmpleadosTotales', 'FN') IS NOT NULL
    DROP FUNCTION dbo.fn_SueldoEmpleadosTotales;
GO

CREATE FUNCTION dbo.fn_SueldoEmpleadosTotales (@Jefe NUMERIC(6,0))
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @Total DECIMAL(12,2) = 0;

    -- Suma los salarios de los empleados directos
    SELECT @Total = SUM(empl_salario)
    FROM Empleado
    WHERE empl_jefe = @Jefe;

    -- Para cada empleado directo, sumar también los de sus empleados (recursivamente)
    DECLARE @Empleado NUMERIC(6,0);
    DECLARE cursor_emp CURSOR FOR
        SELECT empl_codigo
        FROM Empleado
        WHERE empl_jefe = @Jefe;

    OPEN cursor_emp;
    FETCH NEXT FROM cursor_emp INTO @Empleado;
    WHILE @@FETCH_STATUS = 0
    BEGIN
        SET @Total = @Total + dbo.fn_SueldoEmpleadosTotales(@Empleado);
        FETCH NEXT FROM cursor_emp INTO @Empleado;
    END

    CLOSE cursor_emp;
    DEALLOCATE cursor_emp;

    RETURN ISNULL(@Total, 0);
END;
GO


CREATE TRIGGER trg_ValidarSalarioJefe
ON Empleado
AFTER INSERT, UPDATE
AS
BEGIN
    SET NOCOUNT ON;

    IF EXISTS (
        SELECT 1
        FROM inserted I
        CROSS APPLY (SELECT dbo.fn_SueldoEmpleadosTotales(I.empl_codigo) AS TotalEmpleados) X
        WHERE I.empl_salario > (0.2 * X.TotalEmpleados)
    )
    BEGIN
        ROLLBACK TRANSACTION;
    END
END;
GO




/* 15. Cree el/los objetos de base de datos necesarios para que el objeto principal reciba un producto como parametro y retorne el precio del mismo. Se debe prever que el precio de los productos compuestos sera la sumatoria de los componentes del mismo multiplicado por sus respectivas cantidades. No se conocen los nivles de anidamiento posibles de los productos. Se asegura que nunca un producto esta compuesto por si mismo a ningun nivel. El objeto principal debe poder ser utilizado como filtro en el where de una sentencia select */

ALTER FUNCTION dbo.ejercicio15 (@producto CHAR(8))
RETURNS DECIMAL(12,2)
AS
BEGIN
    RETURN dbo.precioCompuesto3(@producto)
END
GO

CREATE FUNCTION dbo.precioCompuesto3 (@producto CHAR(8))
RETURNS DECIMAL(12,2)
AS
BEGIN
    DECLARE @precioProd DECIMAL(12,2) = 0
    DECLARE @prodCompuesto CHAR(8)
    DECLARE @cantProdCompuesto DECIMAL(12,2)

    IF NOT EXISTS(SELECT * FROM Composicion WHERE comp_producto = @producto)
    BEGIN
        SET @precioProd = (SELECT prod_precio FROM Producto WHERE prod_codigo = @producto)
        RETURN @precioProd
    END
    ELSE
    BEGIN
        DECLARE cursor_prod CURSOR FOR 
            SELECT comp_componente, comp_cantidad
            FROM Composicion
            WHERE comp_producto = @producto

        OPEN cursor_prod
        FETCH NEXT FROM cursor_prod INTO @prodCompuesto, @cantProdCompuesto
        WHILE @@FETCH_STATUS = 0
        BEGIN
            SET @precioProd = @precioProd + dbo.precioCompuesto3(@prodCompuesto) * @cantProdCompuesto
            FETCH NEXT FROM cursor_prod INTO @prodCompuesto, @cantProdCompuesto
        END
        CLOSE cursor_prod
        DEALLOCATE cursor_prod

        RETURN @precioProd
    END
END
GO


/* 16. Desarrolle el/los elementos de base de datos necesarios para que ante una venta
automaticamante se descuenten del stock los articulos vendidos. Se descontaran
del deposito que mas producto poseea y se supone que el stock se almacena
tanto de productos simples como compuestos (si se acaba el stock de los
compuestos no se arman combos)
En caso que no alcance el stock de un deposito se descontara del siguiente y asi
hasta agotar los depositos posibles. En ultima instancia se dejara stock negativo
en el ultimo deposito que se desconto. */


CREATE TRIGGER Ejercicio16 ON item_factura FOR INSERT
AS
BEGIN
	DECLARE @prod char(8), @cant decimal(12,2), @comp char(8), @cantComp decimal(12,2), @depo char(2)
	DECLARE cursor_update CURSOR FOR SELECT I.item_producto
											,SUM(I.item_cantidad - D.item_cantidad) 
									FROM inserted I join deleted D 
										on I.item_tipo+I.item_sucursal+I.item_numero = D.item_tipo+D.item_sucursal+D.item_numero
											AND I.item_producto = D.item_producto
									WHERE I.item_cantidad <> D.item_cantidad
									GROUP BY I.item_producto

	OPEN cursor_update
	FETCH NEXT FROM cursor_update 
	INTO @prod,@cant
	WHILE @@FETCH_STATUS = 0
		IF (dbo.EsProductoCompuesto(@prod)) = 1
			BEGIN
				DECLARE cursor_comp CURSOR FOR SELECT comp_componente,comp_cantidad
											FROM Composicion
											WHERE comp_producto = @prod
				OPEN cursor_comp
				FETCH NEXT FROM cursor_comp
				INTO @comp,@cantComp
				WHILE @@FETCH_STATUS = 0
				BEGIN 
					DECLARE @depo decimal(12,2)
					DECLARE @cantidadDepo decimal (12,2)
					DECLARE @cantidadADescontar decimal (12,2) = @cantComp * @cant
					DECLARE cursor_stock CURSOR FOR SELECT stoc_deposito,stoc_cantidad
													FROM STOCK
													WHERE stoc_producto = @prod
													ORDER BY stoc_cantidad DESC
					OPEN cursor_stock
					FETCH NEXT FROM cursor_stock
					INTO @depo,@cantidadDepo
					WHILE @cantidadADescontar <> 0 OR @@FETCH_STATUS = 0
					BEGIN
						IF @cantidadDepo >= @cantidadADescontar * @cant
						BEGIN
							UPDATE STOCK SET stoc_cantidad = stoc_cantidad - @cantidadADescontar
							WHERE stoc_deposito = @depo
							SET @cantidadADescontar = 0
						END
						IF @cantidadDepo < @cantidadADescontar
						BEGIN
							SET @cantidadADescontar -= @cantidadDepo
							UPDATE STOCK SET stoc_cantidad = 0
							WHERE stoc_deposito = @depo
						END
					FETCH NEXT FROM cursor_stock
					INTO @depo,@cantidadDepo
					END
					CLOSE cursor_stock
					DEALLOCATE cursor_stock
				FETCH NEXT FROM cursor_comp
				INTO @comp,@cantComp
				END
				CLOSE cursor_comp
				DEALLOCATE cursor_comp
			END
		ELSE
			BEGIN
				DECLARE @cantidadADescontarSimple decimal (12,2) = @cant
				DECLARE cursor_stock CURSOR FOR SELECT stoc_deposito,stoc_cantidad
												FROM STOCK
												WHERE stoc_producto = @prod
												ORDER BY stoc_cantidad DESC
				OPEN cursor_stock
				FETCH NEXT FROM cursor_stock
				INTO @depo,@cantidadDepo
				WHILE @cantidadADescontar <> 0 OR @@FETCH_STATUS = 0
				BEGIN
					IF @cantidadDepo >= @cant
					BEGIN
						UPDATE STOCK SET stoc_cantidad = stoc_cantidad - @cantidadADescontarSimple
						WHERE stoc_deposito = @depo
						SET @cantidadADescontarSimple = 0
					END
					IF @cantidadDepo < @cantidadADescontarSimple
					BEGIN
						SET @cantidadADescontarSimple -= @cantidadDepo
						UPDATE STOCK SET stoc_cantidad = 0
						WHERE stoc_deposito = @depo
					END
				FETCH NEXT FROM cursor_stock
				INTO @depo,@cantidadDepo
				END
				CLOSE cursor_stock
				DEALLOCATE cursor_stock

			END
END
GO

/* 17. Sabiendo que el punto de reposicion del stock es la menor cantidad de ese objeto
que se debe almacenar en el deposito y que el stock maximo es la maxima
cantidad de ese producto en ese deposito, cree el/los objetos de base de datos
necesarios para que dicha regla de negocio se cumpla automaticamente. No se
conoce la forma de acceso a los datos ni el procedimiento por el cual se
incrementa o descuenta stock */


CREATE TRIGGER dbo.ejercicio17 
ON STOCK
FOR INSERT, UPDATE
AS
BEGIN
	DECLARE @producto CHAR(8),
			@deposito CHAR(8),
			@cantidad DECIMAL(12,2),
			@minimo DECIMAL(12,2),
			@maximo DECIMAL(12,2)

	DECLARE cursor_inserted CURSOR FOR 
		SELECT stoc_cantidad, stoc_punto_reposicion, stoc_stock_maximo, stoc_producto, stoc_deposito
		FROM inserted

	OPEN cursor_inserted
	FETCH NEXT FROM cursor_inserted
	INTO @cantidad, @minimo, @maximo, @producto, @deposito

	WHILE @@FETCH_STATUS = 0
	BEGIN
		IF @cantidad > @maximo
			BEGIN
				PRINT 'No se puede realizar la operación porque se está excediendo la cantidad máxima del producto ' + @producto 
					  + ' en el depósito ' + @deposito 
					  + ' por ' + STR(@cantidad - @maximo) + ' unidades.'
				ROLLBACK
			END
		ELSE IF @cantidad < @minimo
			BEGIN
				PRINT 'El producto ' + @producto 
					  + ' que se encuentra en el depósito ' + @deposito 
					  + ' esta por debajo del mínimo. Reponer stock.'
			END

		FETCH NEXT FROM cursor_inserted
		INTO @cantidad, @minimo, @maximo, @producto, @deposito
	END

	CLOSE cursor_inserted
	DEALLOCATE cursor_inserted
END
GO



/* Crear un stored procedure que reciba:

un código de producto,

una fecha inicial,
y devuelva la mayor cantidad de días consecutivos desde esa fecha en los cuales el producto se vendió (al menos 1 unidad cada día).

El sistema funciona 24/7 → no se saltean domingos ni feriados. */

CREATE PROCEDURE dbo.ejercicio18
    @producto CHAR(8),
    @inicio DATE,
    @dias INT OUTPUT
AS
BEGIN
    DECLARE @fecha_venta DATE,
            @fecha_anterior DATE = NULL,
            @dias_consecutivos INT = 0,
            @max_dias INT = 0

    DECLARE cursor_fechas CURSOR FOR
        SELECT DISTINCT CAST(f.fact_fecha AS DATE)
        FROM Factura f
        JOIN Item_Factura i 
            ON f.fact_tipo = i.item_tipo 
            AND f.fact_sucursal = i.item_sucursal 
            AND f.fact_numero = i.item_numero
        WHERE i.item_producto = @producto 
          AND CAST(f.fact_fecha AS DATE) >= @inicio
        ORDER BY f.fact_fecha

    OPEN cursor_fechas
    FETCH NEXT FROM cursor_fechas INTO @fecha_venta

    WHILE @@FETCH_STATUS = 0
    BEGIN
        IF @fecha_anterior IS NULL
        BEGIN
            SET @dias_consecutivos = 1
        END
        ELSE IF DATEDIFF(DAY, @fecha_anterior, @fecha_venta) = 1
        BEGIN
            SET @dias_consecutivos = @dias_consecutivos + 1
        END
        ELSE
        BEGIN
            SET @dias_consecutivos = 1
        END

        IF @dias_consecutivos > @max_dias
            SET @max_dias = @dias_consecutivos

        SET @fecha_anterior = @fecha_venta

        FETCH NEXT FROM cursor_fechas INTO @fecha_venta
    END

    CLOSE cursor_fechas
    DEALLOCATE cursor_fechas

    SET @dias = @max_dias
END
GO



/* Se desea crear una vista denominada v_item_factura que permita visualizar, para cada ítem de una factura, la identificación de la factura, el nombre del producto, el precio unitario, la cantidad y el total correspondiente a ese ítem.

Sin embargo, se solicita eliminar físicamente los campos item_precio e item_total de la tabla item_factura, ya que se considera que dichos valores no deben almacenarse más en esa tabla.
Además, no está permitido agregar nuevos campos a item_factura.

¿Qué debería implementarse para que la vista v_item_factura pueda mostrar en todo momento la información requerida, tanto para los datos actuales como para los futuros? */

CREATE VIEW v_item_factura AS
SELECT 
    f.fact_tipo,
    f.fact_sucursal,
    f.fact_numero,
    i.item_producto,
    p.prod_detalle AS item_nombre_producto,
    p.prod_precio AS item_precio_unitario,
    i.item_cantidad,
    (p.prod_precio * i.item_cantidad) AS item_total
FROM Item_Factura i
JOIN Factura f ON f.fact_tipo = i.item_tipo 
              AND f.fact_sucursal = i.item_sucursal 
              AND f.fact_numero = i.item_numero
JOIN Producto p ON i.item_producto = p.prod_codigo;
GO
