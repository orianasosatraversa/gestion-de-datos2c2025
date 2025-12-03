--1. Mostrar el código, razón social de todos los clientes cuyo límite de crédito sea mayor o igual a $ 1000 ordenado por código de cliente.

SELECT clie_codigo, clie_razon_social 
FROM Cliente
WHERE clie_limite_credito >= 1000
ORDER BY clie_codigo ASC;

--2. Mostrar el código, detalle de todos los artículos vendidos en el año 2012 ordenados por cantidad vendida.


SELECT 
    p.prod_codigo, 
    p.prod_detalle,
    sum(i.item_cantidad) AS cantidad_total
FROM Item_Factura i 
    JOIN Factura f 
        ON f.fact_tipo = i.item_tipo
        AND f.fact_sucursal = i.item_sucursal
        AND f.fact_numero = i.item_numero
    JOIN Producto p
        ON p.prod_codigo = i.item_producto
WHERE YEAR(f.fact_fecha) = 2012
GROUP BY p.prod_codigo, p.prod_detalle
ORDER BY cantidad_total;

--3. Realizar una consulta que muestre código de producto, nombre de producto y el stock total, sin importar en que deposito se encuentre, los datos deben ser ordenados por nombre del artículo de menor a mayor.

SELECT p.prod_codigo, p.prod_detalle, sum(stoc_cantidad) AS stock_total
FROM Producto p JOIN Stock s 
    ON p.prod_codigo = stoc_producto
GROUP BY p.prod_codigo, p.prod_detalle
ORDER BY p.prod_detalle ASC;

-- 4. Realizar una consulta que muestre para todos los artículos código, detalle y cantidad de artículos que lo componen. Mostrar solo aquellos artículos para los cuales el stock promedio por depósito sea mayor a 100.

SELECT 
    p.prod_codigo, 
    p.prod_detalle,
    COUNT(c.comp_componente) AS cantidad_de_articulos,
    AVG(s.stoc_cantidad) AS promedio_stock
FROM Producto p 
    LEFT JOIN Composicion c 
        ON p.prod_codigo = comp_producto 
    JOIN Stock s 
        ON s.stoc_producto = p.prod_codigo
GROUP BY p.prod_codigo, p.prod_detalle
HAVING AVG(s.stoc_cantidad) > 100;

SELECT 
    c.prod_codigo,
    c.prod_detalle,
    (select 
        count(comp_componente) from Composicion where comp_producto = c.prod_codigo) as componentes_articulos,
    AVG(s.stoc_cantidad)
FROM Producto c JOIN Stock s 
    ON c.prod_codigo = s.stoc_producto
group by c.prod_codigo, c.prod_detalle
having AVG(s.stoc_cantidad) > 100
order by c.prod_codigo asc

-- 5. Realizar una consulta que muestre código de artículo, detalle y cantidad de egresos de stock que se realizaron para ese artículo en el año 2012 (egresan los productos quefueron vendidos). Mostrar solo aquellos que hayan tenido más egresos que en el 2011.

SELECT 
    p.prod_codigo, 
    p.prod_detalle,
    SUM(CASE
            WHEN YEAR(f.fact_fecha) = 2012 
                THEN i.item_cantidad 
                ELSE 0
            END
        ) AS egresos_2012
FROM Producto p 
    JOIN Item_Factura i
        ON p.prod_codigo = i.item_producto
    JOIN Factura f 
        ON f.fact_tipo = i.item_tipo
        AND f.fact_sucursal = i.item_sucursal
        AND f.fact_numero = i.item_numero
GROUP BY p.prod_codigo, p.prod_detalle
HAVING 
    SUM(CASE
        WHEN YEAR(f.fact_fecha) = 2012 
            THEN i.item_cantidad 
            ELSE 0
        END
    ) 
    > 
    SUM(CASE
        WHEN YEAR(f.fact_fecha) = 2011 
            THEN i.item_cantidad 
            ELSE 0
        END
    );


--6. Mostrar para todos los rubros de artículos código, detalle, cantidad de artículos de ese rubro y stock total de ese rubro de artículos. Solo tener en cuenta aquellos artículos que tengan un stock mayor al del artículo ‘00000000’ en el depósito ‘00’.

SELECT 
    r.rubr_id, 
    r.rubr_detalle,
    COUNT(p.prod_rubro) as cantidad_articulos,
    SUM(s.stoc_cantidad) as stoc_total
FROM Rubro r 
    JOIN Producto p 
        ON p.prod_rubro = rubr_id
    JOIN Stock s 
        ON s.stoc_producto = p.prod_codigo
WHERE s.stoc_cantidad > (SELECT stoc_cantidad FROM Stock WHERE stoc_producto = '00000000' and stoc_deposito = '00')
GROUP BY 
    r.rubr_id, 
    r.rubr_detalle
ORDER BY r.rubr_detalle;


 --7. Generar una consulta que muestre para cada artículo código, detalle, mayor precio menor precio y % de la diferencia de precios (respecto del menor Ej.: menor precio = 10, mayor precio =12 => mostrar 20 %). Mostrar solo aquellos artículos que posean stock.

SELECT 
    p.prod_codigo, 
    p.prod_detalle,
    MIN(i.item_precio) AS precio_min,
    MAX(i.item_precio) AS precio_max,
    CAST(((MAX(i.item_precio) - MIN(i.item_precio)) * 100 / MIN(i.item_precio)) AS DECIMAL(10,2)) AS diferencia_porcentaje
 FROM Producto p JOIN Item_Factura i 
    ON p.prod_codigo = i.item_producto
    JOIN Stock s 
    ON s.stoc_producto = p.prod_codigo
 WHERE s.stoc_cantidad > 0
 GROUP BY p.prod_codigo, 
    p.prod_detalle;



-- 8. Mostrar para el o los artículos que tengan stock en todos los depósitos, nombre del artículo, stock del depósito que más stock tiene.

SELECT 
    p.prod_codigo,
    p.prod_detalle,
    MAX(s.stoc_cantidad) AS stock_maximo
FROM Producto p JOIN Stock s
    ON s.stoc_producto = p.prod_codigo
WHERE s.stoc_cantidad > 0
GROUP BY     p.prod_codigo, 
    p.prod_detalle
HAVING 
    (SELECT COUNT(depo_codigo) FROM Deposito)
    =
    COUNT(DISTINCT s.stoc_deposito)


--9. Mostrar el código del jefe, código del empleado que lo tiene como jefe, nombre del mismo y la cantidad de depósitos que ambos tienen asignados.

SELECT 
    e.empl_jefe AS codigo_jefe,
    e.empl_codigo AS codigo_empleado,
    e.empl_nombre,
        (
        SELECT COUNT(DISTINCT d.depo_codigo)
        FROM Deposito d 
        WHERE d.depo_encargado IN (e.empl_codigo, e.empl_jefe)
    ) AS cantidad_depositos
FROM Empleado e JOIN Deposito d
        ON d.depo_encargado = e.empl_codigo
GROUP BY e.empl_codigo, e.empl_jefe, e.empl_nombre;

--10. Mostrar los 10 productos más vendidos en la historia y también los 10 productos menos vendidos en la historia. Además mostrar de esos productos, quien fue el cliente que mayor compra realizo.


SELECT
	P.prod_codigo AS [Codigo vendido]
	,P.prod_detalle [Detalle vendido]
	,(
		SELECT TOP 1 F1.fact_cliente
		FROM Factura F1
			JOIN Item_Factura IFACT1
				ON F1.fact_sucursal = IFACT1.item_sucursal AND F1.fact_numero = IFACT1.item_numero AND F1.fact_tipo = IFACT1.item_tipo
		WHERE P.prod_codigo=IFACT1.item_producto
		GROUP BY F1.fact_cliente
		ORDER BY SUM(IFACT1.item_cantidad) DESC
	) AS [Cliente que realizó la compra]
	
FROM Producto P
	JOIN Item_Factura IFACT
		ON IFACT.item_producto = P.prod_codigo
WHERE 
	P.prod_codigo IN(
		SELECT TOP 10 item_producto
		FROM Item_Factura
		GROUP BY item_producto
		ORDER BY SUM(item_cantidad) DESC
	)
	OR
	P.prod_codigo IN(
		SELECT TOP 10 item_producto
		FROM Item_Factura
		GROUP BY item_producto
		ORDER BY SUM(item_cantidad) ASC
	)
GROUP BY P.prod_codigo,P.prod_detalle

--11. Realizar una consulta que retorne el detalle de la familia, la cantidad diferentes de productos vendidos y el monto de dichas ventas sin impuestos. Los datos se deberán ordenar de mayor a menor, por la familia que más productos diferentes vendidos tenga, solo se deberán mostrar las familias que tengan una venta superior a 20000 pesos para el año 2012.


SELECT 
    fam.fami_detalle,
    COUNT(DISTINCT i.item_producto) AS productos_distintos_vendidos,
    SUM(f.fact_total - f.fact_total_impuestos) AS total_sin_impuestos
FROM Familia fam
    JOIN Producto p 
        ON p.prod_familia = fam.fami_id
    JOIN Item_Factura i 
        ON i.item_producto = p.prod_codigo
    JOIN Factura f 
        ON f.fact_tipo = i.item_tipo
        AND f.fact_sucursal = i.item_sucursal
        AND f.fact_numero = i.item_numero
WHERE YEAR(f.fact_fecha) = 2012
GROUP BY fam.fami_detalle
HAVING SUM(f.fact_total - f.fact_total_impuestos) > 20000
ORDER BY productos_distintos_vendidos DESC;

--12. Mostrar nombre de producto, cantidad de clientes distintos que lo compraron, importe promedio pagado por el producto, cantidad de depósitos en los cuales hay stock del producto y stock actual del producto en todos los depósitos. Se deberán mostrar aquellos productos que hayan tenido operaciones en el año 2012 y los datos deberán ordenarse de mayor a menor por monto vendido del producto

SELECT 
    p.prod_codigo, 
    p.prod_detalle,
    COUNT(DISTINCT f.fact_cliente) AS cantidad_clientes,
    AVG(i.item_precio) AS importe_promedio,
    (SELECT COUNT(DISTINCT stoc_deposito) 
    FROM Stock 
    WHERE stoc_producto = p.prod_codigo
    AND stoc_cantidad > 0
    ) AS despositos_con_stock,
    (SELECT SUM(stoc_cantidad)
        FROM Stock
        WHERE stoc_producto = p.prod_codigo) AS stoc_total
FROM Producto p 
    JOIN Item_Factura i
        ON i.item_producto = p.prod_codigo
    JOIN Factura f
        ON f.fact_tipo = i.item_tipo
        AND f.fact_sucursal = i.item_sucursal
        AND f.fact_numero = i.item_numero
WHERE YEAR(f.fact_fecha) = 2012
GROUP BY p.prod_codigo,   p.prod_detalle
ORDER BY SUM(i.item_cantidad * i.item_precio) DESC;


--13. Realizar una consulta que retorne para cada producto que posea composición nombre del producto,  precio del producto, precio de la sumatoria de los precios por la cantidad  de los productos que lo componen. Solo se deberán mostrar los productos que estén compuestos por más de 2 productos y deben ser ordenados de mayor a menor por cantidad de productos que lo componen.

SELECT
    COMBO.prod_detalle,
    COMBO.prod_precio, 
    SUM(Componente.prod_precio * C.comp_cantidad)
FROM Producto COMBO
    INNER JOIN Composicion C
    ON C.comp_producto = COMBO.prod_codigo
    INNER JOIN Producto Componente
    ON Componente.prod_codigo = C.comp_componente
GROUP BY COMBO.prod_detalle,COMBO.prod_precio
HAVING SUM(C.comp_cantidad) > 2
ORDER BY SUM(C.comp_cantidad) DESC


/*
Escriba una consulta sql que retorne para todos los rubros la cantidad de facturas mal
facturadas por cada mes del año 2011 
Se considera que una factura es incorrecta cuando
en la misma factura se factutan productos de dos rubros diferentes. Si no hay facturas

mal hechas se debe retornar 0. Las columnas que se deben mostrar son:
    1- Codigo de Rubro
    2- Mes
    3- Cantidad de facturas mal realizadas.
*/


select
	MONTH(F.fact_fecha) AS MES_DEL_2011,
	P.prod_rubro AS CODIGO_RUBRO,
	R.rubr_detalle AS DETALLE_RUBRO,
	(
		SELECT COUNT(P2.prod_rubro) FROM Factura F2 JOIN Item_Factura I2 ON F2.fact_tipo+F2.fact_sucursal+F2.fact_numero = I2.item_tipo+I2.item_sucursal+I2.item_numero
		LEFT JOIN Producto P2 ON P2.prod_codigo = I2.item_producto
		WHERE YEAR(F2.fact_fecha) = 2011 AND
			  MONTH(F2.fact_fecha) = MONTH(F.fact_fecha) AND
			  F2.fact_tipo+F2.fact_sucursal+F2.fact_numero = F.fact_tipo+F.fact_sucursal+F.fact_numero AND
			  P2.prod_rubro <> P.prod_rubro
			  group by MONTH(F2.fact_fecha), F2.fact_tipo,F2.fact_sucursal,F2.fact_numero,P2.prod_rubro
	)
from Factura F 
	JOIN Item_Factura I ON F.fact_tipo+F.fact_sucursal+F.fact_numero = I.item_tipo+I.item_sucursal+I.item_numero
	LEFT JOIN Producto P ON P.prod_codigo = I.item_producto
	LEFT JOIN Rubro R ON R.rubr_id = P.prod_rubro
	WHERE YEAR(F.fact_fecha) = 2011
group by MONTH(F.fact_fecha),P.prod_rubro,R.rubr_detalle,F.fact_tipo,F.fact_sucursal,F.fact_numero
ORDER BY  P.prod_rubro,MONTH(F.fact_fecha)



/*
31. Escriba una consulta sql que retorne una estadística por Año y Vendedor que retorne las
siguientes columnas:
 Año.
 Codigo de Vendedor
 Detalle del Vendedor
 Cantidad de facturas que realizó en ese año
 Cantidad de clientes a los cuales les vendió en ese año.
 Cantidad de productos facturados con composición en ese año
 Cantidad de productos facturados sin composicion en ese año.
 Monto total vendido por ese vendedor en ese año
Los datos deberan ser ordenados por año y dentro del año por el vendedor que haya
vendido mas productos diferentes de mayor a menor.
*/

SELECT 
	YEAR(F.fact_fecha) as ANIO,
	E.empl_codigo as Codigo_vendedor,
	E.empl_nombre as Nombre_vendedor,
	E.empl_apellido as Apellido_vendedor,
	(   --
		SELECT COUNT(E2.empl_codigo) FROM Factura F2 LEFT JOIN Empleado E2 ON F2.fact_vendedor = E2.empl_codigo 
		WHERE E2.empl_codigo = E.empl_codigo AND Year(F2.fact_fecha) = Year(F.fact_fecha)
		GROUP BY Year(F2.fact_fecha), E2.empl_nombre , E2.empl_apellido -- es necesario?
	) AS CANT_FACTURAS_ANIO
	
FROM Factura F 
LEFT JOIN Empleado E ON F.fact_vendedor = E.empl_codigo 
GROUP BY  Year(F.fact_fecha), E.empl_nombre , E.empl_apellido,E.empl_codigo
ORDER BY Year(F.fact_fecha)

/*
26. Escriba una consulta sql que retorne un ranking de empleados devolviendo las
siguientes columnas:
 Empleado
 Depósitos que tiene a cargo
 Monto total facturado en el año corriente
 Codigo de Cliente al que mas le vendió
 Producto más vendido
 Porcentaje de la venta de ese empleado sobre el total vendido ese año.
Los datos deberan ser ordenados por venta del empleado de mayor a menor.
*/

select
	E.empl_codigo,
	Count(D.depo_encargado) as Depositos_a_cargo,
	Sum(ISNULL( F.fact_total,0)) as Total_Facturado_anio_corriente,
	(
		Select top 1  F2.fact_cliente from Factura F2 
		Where Year(F2.fact_fecha) = 2012 AND F2.fact_vendedor = E.empl_codigo
		Group by F2.fact_cliente
		order by Count(F2.fact_cliente) DESC
	) as [Codigo de Cliente al que mas le vendió],
	(
		Select top 1  I3.item_producto from Factura F3 
		Join Item_Factura I3 On F3.fact_tipo+F3.fact_sucursal+F3.fact_numero = I3.item_tipo+I3.item_sucursal+I3.item_numero
		Where Year(F3.fact_fecha) = 2012 AND F3.fact_vendedor = E.empl_codigo
		Group by I3.item_producto
		order by SUM(I3.item_cantidad) DESC		
	) as Producto_Mas_vendido ,
	((Sum(ISNULL( F.fact_total,0)) ) / (
												Select Sum(ISNULL( F5.fact_total,0)) from Factura F5
												Where Year(F5.fact_fecha) = 2012 
												) * 100
	) as porcentajeVentaEmpleado
	

from Empleado E Left Join DEPOSITO D ON D.depo_encargado = E.empl_codigo
Left Join Factura F ON F.fact_vendedor = E.empl_codigo AND Year(F.fact_fecha) = 2012



group by E.empl_codigo,D.depo_encargado
order by E.empl_codigo



-- version de otra persona . Tiene un subselect en el from. nose si es valido.
select year(fact_fecha) AÑO,
fact_cliente [CLIENTE MAL COBRADO],
COUNT(fact_cliente) [CANT_FACTURAS]
from Factura
where fact_total - fact_total_impuestos - (select SUM(item_cantidad*item_precio) 
											   from Item_Factura
											   where fact_numero+fact_tipo+fact_sucursal = 
											   item_numero+item_tipo+item_sucursal) > 1
group by YEAR(fact_fecha), fact_cliente
order by 1 asc, 2 asc, 3 desc

------------------------------------------------- encarando por otro lado

-- FACTURAS QUE ESTAN MAL
SELECT FM.item_tipo+FM.item_sucursal+FM.item_numero FROM Item_Factura FM
group by FM.item_tipo+FM.item_sucursal+FM.item_numero
having sum(FM.item_precio*FM.item_cantidad) <> (select FMH.fact_total-FMH.fact_total_impuestos from Factura FMH 
where FMH.fact_tipo+FMH.fact_sucursal+FMH.fact_numero = FM.item_tipo+FM.item_sucursal+FM.item_numero)

-- ej encarado :
select 
	Year(F1.fact_fecha) as ANIO,
	(
		SELECT COUNT(DISTINCT F2.fact_cliente) 
		FROM Factura F2 
		WHERE F2.fact_tipo+F2.fact_sucursal+F2.fact_numero IN (
			SELECT FM.item_tipo+FM.item_sucursal+FM.item_numero FROM Item_Factura FM
			group by FM.item_tipo+FM.item_sucursal+FM.item_numero
			having sum(FM.item_precio*FM.item_cantidad) <> (select FMH.fact_total-FMH.fact_total_impuestos from Factura FMH 
			where FMH.fact_tipo+FMH.fact_sucursal+FMH.fact_numero = FM.item_tipo+FM.item_sucursal+FM.item_numero)
		)
	) AS CLIENTES_MAL_FACTURADOS

FROM Factura F1 
GROUP BY Year(F1.fact_fecha)


/*
19. En virtud de una recategorizacion de productos referida a la familia de los mismos se
solicita que desarrolle una consulta sql que retorne para todos los productos:
 Codigo de producto
 Detalle del producto
 Codigo de la familia del producto
 Detalle de la familia actual del producto
 Codigo de la familia sugerido para el producto
 Detalla de la familia sugerido para el producto

La familia sugerida para un producto es la que poseen la mayoria de los productos cuyo
detalle coinciden en los primeros 5 caracteres.

En caso que 2 o mas familias pudieran ser sugeridas se debera seleccionar la de menor codigo. 
Solo se deben mostrar los productos para los cuales la familia actual sea
diferente a la sugerida Los resultados deben ser ordenados por detalle de producto de manera ascendente
*/


SELECT 
P.prod_codigo,
P.prod_detalle,
P.prod_familia,
F.fami_detalle,
ISNULL((select top 1 fami_id 
from Familia
where substring(fami_detalle,0, 5) = SUBSTRING(prod_detalle, 0, 5)
order by prod_codigo asc), '999') FAMILIA_SUGERIDA,

ISNULL((select top 1 fami_detalle 
from Familia
where substring(fami_detalle,0, 5) = SUBSTRING(prod_detalle, 0, 5)
order by prod_codigo asc), '999') DETALLE_FLIA_SUGERIDA

FROM PRODUCTO P JOIN Familia F ON F.fami_id = P.prod_familia
where prod_familia <> ISNULL(( -----------------------------------simbolo para not equal
							select top 1 fami_id 
							from Familia
							where substring(fami_detalle,0, 5) = SUBSTRING(prod_detalle, 0, 5)
							order by prod_codigo asc), 
					'999')
order by prod_detalle asc



/*

EMPEZANDOLO SIN TERMINAR


18. Escriba una consulta que retorne una estadística de ventas para todos los rubros.
La consulta debe retornar:
DETALLE_RUBRO: Detalle del rubro
VENTAS: Suma de las ventas en pesos de productos vendidos de dicho rubro
PROD1: Código del producto más vendido de dicho rubro
PROD2: Código del segundo producto más vendido de dicho rubro
CLIENTE: Código del cliente que compro más productos del rubro en los últimos 30
días
La consulta no puede mostrar NULL en ninguna de sus columnas y debe estar ordenada
por cantidad de productos diferentes vendidos del rubro.
*/



/* select 
	R.rubr_detalle as DetalleRubro,
	(
		Select Sum(I2.item_cantidad * I2.item_precio) from Item_Factura I2 
			JOIN Producto P2 ON I2.item_producto = P2.prod_codigo
				where I2.item_tipo+I2.item_sucursal+I2.item_numero = F.fact_tipo+F.fact_sucursal+F.fact_numero AND
					  P2.prod_rubro = R.rubr_id			
	) AS VENTAS_EN_PESOS_RUBRO,
	(SELECT TOP 1 COUNT(F3.fact_cliente) FROM Factura F3 
		JOIN Item_Factura I3 ON
	GROUP BY F3.fact_cliente )
		FROM Rubro R 
		LEFT JOIN Producto P ON P.prod_rubro = R.rubr_id
		RIGHT JOIN Item_Factura I ON I.item_producto = P.prod_codigo
		JOIN Factura F ON F.fact_tipo+F.fact_sucursal+F.fact_numero=I.item_tipo+I.item_sucursal+I.item_numero
		GROUP BY R.rubr_id,R.rubr_detalle , F.fact_tipo,F.fact_sucursal,F.fact_numero
 */

        /*
17. Escriba una consulta que retorne una estadística de ventas por año y mes para cada
producto.
La consulta debe retornar:
PERIODO: Año y mes de la estadística con el formato YYYYMM
PROD: Código de producto
DETALLE: Detalle del producto
CANTIDAD_VENDIDA = Cantidad vendida del producto en el periodo
VENTAS_AÑO_ANT= Cantidad vendida del producto en el mismo mes del periodo
pero del año anterior
CANT_FACTURAS= Cantidad de facturas en las que se vendió el producto en el periodo
La consulta no puede mostrar NULL en ninguna de sus columnas 
y debe estar ordenada por periodo y código de producto.
*/


--OMG IT WORKS! BUT IDK IF IS GREAT
SELECT 
FORMAT(F.fact_fecha, 'yyyy/MM') as Periodo,
P.prod_codigo AS COD_PROD,
P.prod_detalle AS DETALLE,
Sum(ISNULL(I.item_cantidad,0)) AS CANTIDAD_VENDIDA,
(
SELECT ISNULL(SUM(ISNULL(I2.item_cantidad,0)),0) 
FROM Item_Factura I2 
JOIN Factura F2 ON F2.fact_tipo=I2.item_tipo AND F2.fact_sucursal = I2.item_sucursal AND F2.fact_numero = I2.item_numero
WHERE I2.item_producto = P.prod_codigo
	AND YEAR(F2.fact_fecha) = YEAR(F.fact_fecha) - 1
	AND MONTH(F2.fact_fecha) = MONTH(F.fact_fecha)
) as VENTAS_ANIO_ANT,

COUNT(*) AS CANTIDAD_FACTURA
FROM PRODUCTO P 
JOIN  Item_Factura I ON P.prod_codigo = I.item_producto
JOIN Factura F ON F.fact_tipo+F.fact_sucursal+F.fact_numero =  I.item_tipo+I.item_sucursal+I.item_numero
GROUP BY P.prod_codigo,P.prod_detalle,F.fact_fecha
ORDER BY  F.fact_fecha, P.prod_codigo DESC


/*23. Realizar una consulta SQL que para cada año muestre :
- Año
- El producto con composición más vendido para ese año.
- Cantidad de productos que componen directamente al producto más vendido
- La cantidad de facturas en las cuales aparece ese producto.
- El código de cliente que más compro ese producto.
- El porcentaje que representa la venta de ese producto respecto al total de venta
del año.
El resultado deberá ser ordenado por el total vendido por año en forma descendente*/

SELECT YEAR(F1.fact_fecha)
	,IFACT1.item_producto
	,(
		SELECT COUNT(*)
		FROM Producto Prod
			INNER JOIN Composicion C
				ON C.comp_producto = Prod.prod_codigo
			INNER JOIN Producto Componente
				ON Componente.prod_codigo = C.comp_componente
		WHERE Prod.prod_codigo = IFACT1.item_producto
	) AS [Productos que componen el mas vendido]
	,(
		SELECT COUNT(DISTINCT F.fact_numero+F.fact_sucursal+F.fact_tipo)
		FROM Factura F
			INNER JOIN Item_Factura IFACT
				ON F.fact_tipo = IFACT.item_tipo AND F.fact_numero = IFACT.item_numero AND F.fact_sucursal = IFACT.item_sucursal
			INNER JOIN Producto Prod
				ON Prod.prod_codigo = IFACT.item_producto
			INNER JOIN Composicion C
				ON C.comp_producto = Prod.prod_codigo
		WHERE Prod.prod_codigo = IFACT1.item_producto AND YEAR(F.fact_fecha) = YEAR(F1.fact_fecha)
	) AS [Cantidad de facturas]
	,(
		SELECT TOP 1 F.fact_cliente
		FROM Factura F
			INNER JOIN Item_Factura IFACT
				ON F.fact_tipo = IFACT.item_tipo AND F.fact_numero = IFACT.item_numero AND F.fact_sucursal = IFACT.item_sucursal
		WHERE IFACT.item_producto = IFACT1.item_producto AND YEAR(F.fact_fecha) = YEAR(F1.fact_fecha)
		GROUP BY F.fact_cliente
		ORDER BY SUM(IFACT.item_cantidad) DESC
	)
	,(
		SELECT ( SUM(IFACT.item_cantidad) /
					(
						SELECT TOP 1 SUM(item_cantidad)
						FROM Item_Factura
							INNER JOIN Factura
								ON fact_numero = item_numero AND fact_tipo = item_tipo AND fact_sucursal = item_sucursal
						WHERE YEAR(fact_fecha) = YEAR(F1.fact_fecha)
					) *100
					
				)
		FROM Factura F
			INNER JOIN Item_Factura IFACT
				ON F.fact_tipo = IFACT.item_tipo AND F.fact_numero = IFACT.item_numero AND F.fact_sucursal = IFACT.item_sucursal
		WHERE IFACT.item_producto = IFACT1.item_producto AND YEAR(F.fact_fecha) = YEAR(F1.fact_fecha)
	)
FROM Factura F1
	INNER JOIN Item_Factura IFACT1
		ON F1.fact_tipo = IFACT1.item_tipo AND F1.fact_numero = IFACT1.item_numero AND F1.fact_sucursal = IFACT1.item_sucursal
WHERE IFACT1.item_producto = (
								SELECT TOP 1 P.prod_codigo
								FROM Producto P
									INNER JOIN Composicion C
										ON C.comp_producto = P.prod_codigo
									INNER JOIN Item_Factura IFACT
										ON IFACT.item_producto = P.prod_codigo
									INNER JOIN Factura F
										ON F.fact_tipo = IFACT.item_tipo AND F.fact_numero = IFACT.item_numero AND F.fact_sucursal = IFACT.item_sucursal
								WHERE YEAR(F1.fact_fecha) = YEAR(F.fact_fecha)
								ORDER BY (IFACT.item_producto * IFACT.item_cantidad) DESC
							)						
GROUP BY YEAR(F1.fact_fecha),IFACT1.item_producto
ORDER BY SUM(IFACT1.item_cantidad) DESC

/*
SELECT  YEAR(F.fact_fecha) 'Año',
		I.item_producto 'Producto mas vendido',
		(SELECT COUNT(*) FROM Composicion WHERE comp_producto = I.item_producto) 'Cant. Componentes',
		COUNT(DISTINCT F.fact_tipo + F.fact_sucursal + F.fact_numero) 'Facturas',
		(SELECT TOP 1 fact_cliente
		FROM Factura JOIN Item_Factura
			ON fact_tipo + fact_sucursal + fact_numero = item_tipo + item_sucursal + item_numero
		WHERE YEAR(fact_fecha) = YEAR(F.fact_fecha) AND item_producto = I.item_producto
		GROUP BY fact_cliente
		ORDER BY SUM(item_cantidad) DESC) 'Cliente mas Compras',
		SUM(ISNULL(I.item_cantidad, 0)) /
			(SELECT SUM(item_cantidad)
			FROM Factura JOIN Item_Factura
				ON fact_tipo + fact_sucursal + fact_numero = item_tipo + item_sucursal + item_numero
			WHERE YEAR(fact_fecha) = YEAR(F.fact_fecha))*100 'Porcentaje'
FROM Factura F JOIN Item_Factura I
    ON (F.fact_tipo + F.fact_sucursal + F.fact_numero = I.item_tipo + I.item_sucursal + I.item_numero)
WHERE  I.item_producto = (SELECT TOP 1 item_producto
							   FROM Item_Factura
							   JOIN Composicion
							     ON item_producto = comp_producto
							   JOIN Factura
							     ON fact_tipo + fact_sucursal + fact_numero = item_tipo + item_sucursal + item_numero
							 WHERE YEAR(fact_fecha) = YEAR(F.fact_fecha)
							 GROUP BY item_producto
							 ORDER BY SUM(item_cantidad) DESC)
GROUP BY YEAR(F.fact_fecha), I.item_producto
ORDER BY SUM(I.item_cantidad) DESC
 */

--------

--1. Sabiendo que en todos los años que operó la empresa, se venden productos sin composición, se pide una consulta SQL que para cada año muestre:

    --a. Año
    --b. El producto sin composición más vendido para ese año.
    --c. Cantidad de facturas en las que se vendió ese producto con una cantidad igual a 1.
    --d. El número de la factura más vieja del año donde ese producto se vendió.
    --e. El código de cliente que más compró ese producto.
    --f. El promedio de ventas en cantidades de ese producto con respecto al total del año. Dicho valor con redondeo simétrico a 2 decimales.

-- No se permite el uso de subconsultas en el FROM.


/* 
1. Realizar una consulta SQL que para cada año muestre:
- Año
- El producto sin composición más vendido para ese año.
- Cantidad de facturas en las que se vendió ese producto con una cantidad igual a 1.
- El número de la factura más vieja del año donde ese producto se vendió.
- El código de cliente que más compró ese producto.
- El porcentaje que representa la venta de ese producto respecto al total de venta del año.
El resultado deberá ser ordenado por el total vendido por año en forma descendente.
*/

SELECT 
    year(f.fact_fecha) as anio,
    (
        select TOP 1 
        imv.item_producto
        from item_factura imv
        join factura fmv on imv.item_sucursal = fmv.fact_sucursal  and imv.item_numero = fmv.fact_numero  and imv.item_tipo = fmv.fact_tipo
        where year(fmv.fact_fecha) = year(f.fact_fecha) and imv.item_producto not in (select comp_producto from composicion)
        group by imv.item_producto
        order by sum(imv.item_cantidad) desc
    ) 'mas vendido',
    (
        select count(distinct f1.fact_tipo + f1.fact_sucursal + f1.fact_numero)
        from factura f1 join item_factura i1  on i1.item_tipo = f1.fact_tipo  and i1.item_sucursal = f1.fact_sucursal  and i1.item_numero = f1.fact_numero
        where year(f1.fact_fecha) = year(f.fact_fecha)
          and i1.item_producto = (
                select TOP 1 imv.item_producto
                from item_factura imv
                join factura fmv on imv.item_sucursal = fmv.fact_sucursal   and imv.item_numero = fmv.fact_numero  and imv.item_tipo = fmv.fact_tipo
                where year(fmv.fact_fecha) = year(f.fact_fecha)
                  and imv.item_producto not in (select comp_producto from composicion)
                group by imv.item_producto
                order by sum(imv.item_cantidad) desc
          )
          and i1.item_cantidad = 1
    ) as 'cantidad de f en el que se vendio 1',
    (
        select top 1 f2.fact_numero
        from factura f2
        join item_factura i2  on i2.item_tipo = f2.fact_tipo and i2.item_sucursal = f2.fact_sucursal  and i2.item_numero = f2.fact_numero
        where year(f2.fact_fecha) = year(f.fact_fecha)
          and i2.item_producto = (
                select TOP 1 imv.item_producto
                from item_factura imv
                join factura fmv on imv.item_sucursal = fmv.fact_sucursal  and imv.item_numero = fmv.fact_numero  and imv.item_tipo = fmv.fact_tipo
                where YEAR(fmv.fact_fecha) = year(f.fact_fecha) and imv.item_producto not in (select comp_producto from composicion)
                group by imv.item_producto
                order by sum(imv.item_cantidad) desc
          )
        order by f2.fact_fecha asc
    ) 'f mas vieja',
    (
        select top 1 f3.fact_cliente
        from factura f3
        join item_factura i3 
            on i3.item_tipo = f3.fact_tipo 
           and i3.item_sucursal = f3.fact_sucursal 
           and i3.item_numero = f3.fact_numero
        where year(f3.fact_fecha) = year(f.fact_fecha)
          and i3.item_producto = (
                select top 1 imv.item_producto
                from item_factura imv
                join factura fmv 
                    on imv.item_sucursal = fmv.fact_sucursal  and imv.item_numero = fmv.fact_numero  and imv.item_tipo = fmv.fact_tipo
                where year(fmv.fact_fecha) = year(f.fact_fecha)
                  and imv.item_producto not in (select comp_producto from composicion)
                group by imv.item_producto
                order by sum(imv.item_cantidad) desc
          )
        group by f3.fact_cliente
        order by sum(i3.item_cantidad) desc
    ) 'cliente que mas compro',
    (
        CAST((
            select sum(i4.item_cantidad)
            from factura f4
            join item_factura i4 
                on i4.item_tipo = f4.fact_tipo 
               and i4.item_sucursal = f4.fact_sucursal 
               and i4.item_numero = f4.fact_numero
            where year(f4.fact_fecha) = year(f.fact_fecha)
              and i4.item_producto = (
                    select top 1 imv.item_producto
                    from item_factura imv
                    join factura fmv 
                        on imv.item_sucursal = fmv.fact_sucursal 
                       and imv.item_numero = fmv.fact_numero 
                       and imv.item_tipo = fmv.fact_tipo
                    WHERE year(fmv.fact_fecha) = year(f.fact_fecha)
                      and imv.item_producto not in (select comp_producto from composicion)
                    group by imv.item_producto
                    order by sum(imv.item_cantidad) desc
              )
        ) * 100.0 / ( select sum(i5.item_cantidad) from factura f5 join item_factura i5  on i5.item_tipo = f5.fact_tipo  and i5.item_sucursal = f5.fact_sucursal  and i5.item_numero = f5.fact_numero where year(f5.fact_fecha) = year(f.fact_fecha) ) as decimal(10,2))
    ) '% sobre el total'
from factura f
group by year(f.fact_fecha) order by anio desc







-- PARCIALES

--1) Diseñar una consulta SQL que identifique a los vendedores cuya suma de ventas durante los últimos dos meses consecutivos ha sido inferior a la suma de ventas en los mismos dos meses consecutivos del año anterior.

    -- 1.⁠ ⁠El número de fila (por la cantidad de facturas emitidas).
    -- 2.⁠ ⁠El nombre del vendedor.
    -- 3.⁠ ⁠La cantidad de empleados a cargo de cada vendedor.
    -- 4.⁠ ⁠La cantidad de clientes a los que vendió en total.

SELECT 
    ROW_NUMBER() OVER (ORDER BY COUNT(DISTINCT f.fact_numero)) AS [Fila],
    e.empl_nombre,
    (
        SELECT COUNT(DISTINCT e2.empl_codigo) 
        FROM Empleado e2 
        WHERE e2.empl_jefe = f.fact_vendedor
    ) AS [Cantidad de Empleados a Cargo],
    (
        SELECT COUNT(DISTINCT f2.fact_cliente) FROM Factura f2 
        WHERE f2.fact_vendedor = f.fact_vendedor
    ) AS [Cantidad clientes en total]
FROM Factura f
    JOIN Empleado e 
        ON f.fact_vendedor = e.empl_codigo
GROUP BY f.fact_vendedor,e.empl_nombre
HAVING (SELECT SUM(f1.fact_total)
           FROM Factura f1
           WHERE f1.fact_vendedor = f.fact_vendedor
                 AND YEAR(f1.fact_fecha) = YEAR((SELECT MAX(fact_fecha) FROM Factura ))
                 AND MONTH(f1.fact_fecha) IN ( MONTH((SELECT MAX(fact_fecha) FROM Factura )),  MONTH((SELECT MAX(fact_fecha) FROM Factura )) -1)
         GROUP BY f1.fact_vendedor -- Total del primer año
        ) <
        (SELECT SUM(f2.fact_total)
           FROM Factura f2
           WHERE f2.fact_vendedor = f.fact_vendedor
                 AND YEAR(f2.fact_fecha) = YEAR((SELECT MAX(fact_fecha) FROM Factura )) - 1
                 AND MONTH(f2.fact_fecha) IN ( MONTH((SELECT MAX(fact_fecha) FROM Factura )),  MONTH((SELECT MAX(fact_fecha) FROM Factura )) -1)
         GROUP BY f2.fact_vendedor -- Total del año anterior
        )
ORDER BY SUM(f.fact_total) DESC


-- opcion 2


SELECT  ROW_NUMBER() OVER (ORDER BY e.empl_codigo,e.empl_nombre) as nroFila
		,e.empl_nombre
		,(
		   SELECT COUNT(e2.empl_codigo) 
		   FROM Empleado e2 
		   WHERE e2.empl_jefe = e.empl_codigo
	   ) as cantEmpleados
	    ,  ( 
			 select COUNT(DISTINCT fact_cliente) from Factura f2
			 where f2.fact_vendedor = e.empl_codigo) as  cantClientes
FROM Empleado e
JOIN Factura f ON f.fact_vendedor = e.empl_codigo
GROUP BY e.empl_codigo
		,e.empl_nombre

HAVING (SELECT SUM(f1.fact_total)
		   FROM Factura f1
		   WHERE f1.fact_vendedor = e.empl_codigo
				 AND YEAR(f1.fact_fecha) = YEAR((SELECT MAX(fact_fecha) FROM Factura ))
				 AND MONTH(f1.fact_fecha) IN ( MONTH((SELECT MAX(fact_fecha) FROM Factura )),  MONTH((SELECT MAX(fact_fecha) FROM Factura )) -1)
		 GROUP BY f1.fact_vendedor -- Total del primer a�od
		) <
		(SELECT SUM(f2.fact_total)
		   FROM Factura f2
		   WHERE f2.fact_vendedor = e.empl_codigo
				 AND YEAR(f2.fact_fecha) = YEAR((SELECT MAX(fact_fecha) FROM Factura )) - 1
				 AND MONTH(f2.fact_fecha) IN ( MONTH((SELECT MAX(fact_fecha) FROM Factura )),  MONTH((SELECT MAX(fact_fecha) FROM Factura )) -1)
		 GROUP BY f2.fact_vendedor -- Total del a�o anterior
		)

ORDER BY SUM(f.fact_total) DESC







--El resultado debe estar ordenado en forma descendente según el monto total de ventas del vendedor (de mayor a menor)
--Nota: No se permiten select en el from, es decir, select... from (select...) as T Ni WITH, ni tablas temporales.



-- PARCIAL


-- 1. El objetivo es realizar una consulta SQL que identifique a los productos que fueron comprados en todos los años impares que hay registrados en la base. De esos productos se debe mostrar los siguientes datos:
    -- El número de fila (orden correlativo).
    -- El nombre del producto.
    -- Monto comprado en ARS.

-- El resultado debe estar ordenado en forma descendente según el cantidad total de comprado (de mayor a menor) en el último año.

--Nota: No se permiten select en el from, es decir, select … from (select …) as T, .. Ni WITH, ni tablas temporales.


SELECT 
    ROW_NUMBER() OVER (
        ORDER BY 
            (SELECT SUM(I2.item_cantidad * I2.item_precio)
             FROM Item_Factura I2
             JOIN Factura F2 ON F2.fact_tipo = I2.item_tipo
                            AND F2.fact_sucursal = I2.item_sucursal
                            AND F2.fact_numero = I2.item_numero
             WHERE I2.item_producto = P.prod_codigo
               AND YEAR(F2.fact_fecha) = (
                   SELECT MAX(YEAR(F3.fact_fecha))
                   FROM Factura F3
                   WHERE YEAR(F3.fact_fecha) % 2 = 1
               )
            ) DESC
    ) AS [Nro Fila],
    P.prod_detalle AS [Nombre Producto],
    SUM(I.item_cantidad * I.item_precio) AS [Monto Comprado ARS]
FROM Producto P
JOIN Item_Factura I ON I.item_producto = P.prod_codigo
JOIN Factura F ON F.fact_tipo = I.item_tipo 
              AND F.fact_sucursal = I.item_sucursal 
              AND F.fact_numero = I.item_numero
WHERE YEAR(F.fact_fecha) % 2 = 1
GROUP BY P.prod_codigo, P.prod_detalle
HAVING COUNT(DISTINCT YEAR(F.fact_fecha)) = (
    SELECT COUNT(DISTINCT YEAR(fact_fecha)) 
    FROM Factura 
    WHERE YEAR(fact_fecha) % 2 = 1
)
ORDER BY 
    (SELECT SUM(I2.item_cantidad * I2.item_precio)
     FROM Item_Factura I2
     JOIN Factura F2 ON F2.fact_tipo = I2.item_tipo
                    AND F2.fact_sucursal = I2.item_sucursal
                    AND F2.fact_numero = I2.item_numero
     WHERE I2.item_producto = P.prod_codigo
       AND YEAR(F2.fact_fecha) = (
           SELECT MAX(YEAR(F3.fact_fecha))
           FROM Factura F3
           WHERE YEAR(F3.fact_fecha) % 2 = 1
       )
    ) DESC;





--18. Escriba una consulta que retorne una estadística de ventas para todos los rubros.
--La consulta debe retornar:
--DETALLE_RUBRO: Detalle del rubro
--VENTAS: Suma de las ventas en pesos de productos vendidos de dicho rubro
--PROD1: Código del producto más vendido de dicho rubro
--PROD2: Código del segundo producto más vendido de dicho rubro
--CLIENTE: Código del cliente que compro más productos del rubro en los últimos 30
--días
--La consulta no puede mostrar NULL en ninguna de sus columnas y debe estar ordenada
--por cantidad de productos diferentes vendidos del rubro.

SELECT 
    r.rubr_detalle,
    SUM(i.item_cantidad * i.item_precio) AS ventas,

    -- Producto más vendido del rubro
    (SELECT TOP 1 p2.prod_codigo
     FROM producto p2
     INNER JOIN Item_Factura i2 ON i2.item_producto = p2.prod_codigo
     WHERE p2.prod_rubro = r.rubr_id
     GROUP BY p2.prod_codigo
     ORDER BY SUM(i2.item_cantidad * i2.item_precio) DESC
    ) AS masVendido,

    -- Segundo producto más vendido del rubro
    ISNULL(
        (SELECT TOP 1 p2.prod_codigo
         FROM producto p2
         INNER JOIN Item_Factura i2 ON p2.prod_codigo = i2.item_producto
         WHERE p2.prod_rubro = r.rubr_id
           AND p2.prod_codigo NOT IN (
                SELECT TOP 1 p2.prod_codigo
                FROM producto p2
                INNER JOIN Item_Factura i2 ON p2.prod_codigo = i2.item_producto
                WHERE p2.prod_rubro = r.rubr_id
                GROUP BY p2.prod_codigo
                ORDER BY SUM(i2.item_cantidad) DESC
           )
         GROUP BY p2.prod_codigo
         ORDER BY SUM(i2.item_cantidad) DESC
        ), '0000000'
    ) AS sdoMasVendido,

    -- Cliente con más compras en los últimos 31 días
    ISNULL((
        SELECT TOP 1 f.fact_cliente
        FROM Factura f
        INNER JOIN Item_Factura i ON f.fact_numero = i.item_numero
             AND f.fact_sucursal = i.item_sucursal
             AND f.fact_tipo = i.item_tipo
        INNER JOIN Producto p ON i.item_producto = p.prod_codigo
        WHERE DATEDIFF(DAY, f.fact_fecha, GETDATE()) < 31
          AND p.prod_rubro = r.rubr_id
        GROUP BY f.fact_cliente
        ORDER BY SUM(i.item_cantidad) DESC
    ), 0) AS Cliente

FROM Rubro r
GROUP BY r.rubr_detalle, r.rubr_id
ORDER BY r.rubr_detalle;

-------------------------------- otro parcial 

--1. El objetivo es realizar una consulta SQL que identifique a los clientes que compraron productos que pertenezcan a dos rankings distintos del año 2012:

    --Los 10 productos más vendidos en 2012.
    --Los 10 productos menos vendidos en 2012 (considerando únicamente los 10 productos con menor cantidad vendida, incluso si hay más de 10 productos con el mismo valor mínimo).

--La consulta debe devolver los siguientes datos:

    --El número de fila (orden correlativo)
    --El nombre del cliente.
    --Si es cliente en el Ranking de los más vendidos.
    --Cantidad total de facturas del cliente.
--El resultado debe estar ordenado en forma descendente según el monto total de compras del cliente (de mayor a menor).
--Nota: No se permiten select en el from, es decir, select … from (select …) as T, ...
--Ni WITH, ni tablas temporales.

SELECT 
    ROW_NUMBER() OVER(ORDER BY SUM(i.item_cantidad * i.item_precio) DESC) AS nro_fila,
    cl.clie_razon_social as Cliente,
    (CASE 
        WHEN EXISTS (
            SELECT 1
            FROM Item_Factura i2
            JOIN Factura f2 ON f2.fact_tipo = i2.item_tipo
                           AND f2.fact_sucursal = i2.item_sucursal
                           AND f2.fact_numero = i2.item_numero
            WHERE YEAR(f2.fact_fecha) = 2012
              AND i2.item_producto IN (SELECT TOP 10 i3.item_producto
                                       FROM Item_Factura i3
                                       JOIN Factura f3 ON f3.fact_tipo = i3.item_tipo
                                                      AND f3.fact_sucursal = i3.item_sucursal
                                                      AND f3.fact_numero = i3.item_numero
                                       WHERE YEAR(f3.fact_fecha) = 2012
                                       GROUP BY i3.item_producto
                                       ORDER BY SUM(i3.item_cantidad) DESC)
              AND f2.fact_cliente = f.fact_cliente
        )
        THEN 'SI'
        ELSE 'NO'
    END) AS [Ranking Mas Vendidos],
    COUNT(DISTINCT f.fact_numero) AS cantidad_factura_cliente
FROM Factura f
    JOIN Item_Factura i 
        ON f.fact_tipo = i.item_tipo
        AND f.fact_sucursal = i.item_sucursal
        AND f.fact_numero = i.item_numero
    JOIN Cliente cl 
        ON f.fact_cliente = cl.clie_codigo
WHERE  (i.item_producto IN (SELECT TOP 10 i2.item_producto
                FROM Item_Factura i2
                JOIN Factura f2 ON f2.fact_tipo = i2.item_tipo
                               AND f2.fact_sucursal = i2.item_sucursal
                               AND f2.fact_numero = i2.item_numero
                WHERE YEAR(f2.fact_fecha) = 2012
                GROUP BY i2.item_producto
                ORDER BY SUM(i2.item_cantidad) DESC
            )
        ) OR
        (i.item_producto IN (SELECT TOP 10 i2.item_producto
                FROM Item_Factura i2
                JOIN Factura f2 ON f2.fact_tipo = i2.item_tipo
                               AND f2.fact_sucursal = i2.item_sucursal
                               AND f2.fact_numero = i2.item_numero
                WHERE YEAR(f2.fact_fecha) = 2012
                GROUP BY i2.item_producto
                ORDER BY SUM(i2.item_cantidad) ASC
            )
        )
GROUP BY f.fact_cliente, cl.clie_razon_social
ORDER BY SUM(i.item_cantidad * i.item_precio) DESC


-- 1. Se requiere armar una estadística que retorne para cada año y familia el cliente que menos productos diferentes compró y que más monto compró para ese año y familia.
    -- Año, Razón Social Cliente, Familia, Cantidad de unidades compradas de esa familia.
-- Los resultados deben ser ordenados por año de menor a mayor y, para cada año, ordenados por la familia que menos productos tenga asignados.
-- NOTA: No se permite el uso de sub-selects en el FROM.

SELECT YEAR(f.fact_fecha) as anio,
    cl.clie_razon_social as razon_social_cliente,
    fam.fami_detalle as Familia,
    SUM(i.item_cantidad) AS unidades_compradas
FROM Factura f JOIN Cliente cl
    ON f.fact_cliente = cl.clie_codigo
JOIN Item_Factura i 
    ON f.fact_tipo = i.item_tipo AND f.fact_sucursal = i.item_sucursal AND f.fact_numero = i.item_numero
JOIN Producto p ON i.item_producto = p.prod_codigo
JOIN Familia fam ON fam.fami_id = p.prod_familia
WHERE cl.clie_codigo = (
    SELECT TOP 1 f2.fact_cliente
    FROM Factura f2 
    JOIN Item_Factura i2 
        ON f2.fact_tipo = i2.item_tipo AND f2.fact_sucursal = i2.item_sucursal AND f2.fact_numero = i2.item_numero
    JOIN Producto p2 ON i2.item_producto = p2.prod_codigo
    WHERE YEAR(f2.fact_fecha) = YEAR(f.fact_fecha)
      AND p2.prod_familia = fam.fami_id
    GROUP BY f2.fact_cliente
    ORDER BY COUNT(DISTINCT i2.item_producto) ASC, SUM(i2.item_cantidad * i2.item_precio) DESC
)
GROUP BY year(f.fact_fecha), fam.fami_id, cl.clie_razon_social, fam.fami_detalle
ORDER BY 
    YEAR(f.fact_fecha) ASC
    ,(SELECT COUNT(*) FROM Producto WHERE prod_familia = fam.fami_id) ASC












-- PARCIAL 7/10/2025 Gestion de Datos

-- Sabiendo que en el deposito '05' solo se almacenan los productos que se venden en la sucursal '0005' y viceversa. Se pide una consulta que para el año 2012 retorne en dicha sucursal lo siguiente

SELECT 
-- (a.) detalle del producto
    p.prod_detalle,
-- (b.) descripcion del envase si lo tuviera
    e.enva_detalle,
-- (c.) cantidad total de items vendidos
    SUM(i.item_cantidad) as cantidad_total,
-- (d.) porcentaje de ventas de dicho producto en referencia al total de ventas del 2012 para todas las sucursales de dicho producto

    (
    (SELECT COUNT(i3.item_producto) 
    FROM Item_Factura i3 
    WHERE i3.item_producto = p.prod_codigo
    AND i.item_sucursal = '0005'
    ) / 
    (SELECT COUNT(i4.item_producto)
    FROM Item_Factura i4 
    WHERE i4.item_producto = p.prod_codigo
    ) 
    * 100) as porcentaje_de_ventas,

-- (e.) solo para los productos que tengas stock 0 en dicho deposito: nombre del ultimo cliente que lo compro, caso contrario mostrar la cadena vacia
    ISNULL
    ( (SELECT TOP 1 cl2.clie_razon_social 
            FROM Factura f2
            JOIN Cliente cl2 
                ON f2.fact_cliente = cl2.clie_codigo
            JOIN Item_Factura i2
                ON f2.fact_tipo = i2.item_tipo 
                    AND f2.fact_sucursal = i2.item_sucursal 
                    AND f2.fact_numero = i2.item_numero
            JOIN Stock s2 
                ON s2.stoc_producto = i2.item_producto
            WHERE i2.item_producto = p.prod_codigo
                AND f2.fact_sucursal = '0005'
                AND s2.stoc_deposito = '05'
                AND s2.stoc_cantidad = 0
            ORDER BY f2.fact_fecha DESC
    ), '') as ultimo_cliente
FROM Factura f 
    JOIN Item_factura i 
        ON f.fact_tipo = i.item_tipo AND f.fact_sucursal = i.item_sucursal AND f.fact_numero = i.item_numero
    JOIN Producto p
        ON i.item_producto = p.prod_codigo
    LEFT JOIN Envases e
        ON p.prod_envase = e.enva_codigo
WHERE YEAR(f.fact_fecha) = 2012
    AND f.fact_sucursal = '0005'
GROUP BY p.prod_codigo, p.prod_detalle, e.enva_detalle, i.item_sucursal
ORDER BY 
    MAX(i.item_precio) DESC,
    p.prod_codigo DESC;

SELECT * FROM Factura 

SELECT * FROM Cliente 

