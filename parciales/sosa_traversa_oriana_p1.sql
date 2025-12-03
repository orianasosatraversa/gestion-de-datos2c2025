-- PARCIAL 7/10/2025 Gestion de Datos
-- Alumno: Oriana Sosa Traversa

-- Sabiendo que en el deposito '05' solo se almacenan los productos que se venden en la sucursal '0005' y viceversa. Se pide una consulta que para el año 2012 retorne en dicha sucursal lo siguiente
-- (a.) detalle del producto
-- (b.) descripcion del envase si lo tuviera
-- (c.) cantidad total de items vendidos
-- (d.) porcentaje de ventas de dicho producto en referencia al total de ventas del 2012 para todas las sucursales de dicho producto
-- (e.) solo para los productos que tengas stock 0 en dicho deposito: nombre del ultimo cliente que lo compro, caso contrario mostrar la cadena vacia

SELECT 

    p.prod_detalle,
    e.enva_detalle,
    SUM(i.item_cantidad) as cantidad_total,
(
    (
        SELECT SUM(i3.item_cantidad)
        FROM Item_Factura i3
        JOIN Factura f3 ON f3.fact_tipo = i3.item_tipo
                       AND f3.fact_sucursal = i3.item_sucursal
                       AND f3.fact_numero = i3.item_numero
        WHERE i3.item_producto = p.prod_codigo
          AND f3.fact_sucursal = '0005'
          AND YEAR(f3.fact_fecha) = 2012
    ) * 100.0
    /
    ISNULL(
        (SELECT SUM(i4.item_cantidad)
        FROM Item_Factura i4
        JOIN Factura f4 
            ON f4.fact_tipo = i4.item_tipo
            AND f4.fact_sucursal = i4.item_sucursal
            AND f4.fact_numero = i4.item_numero
        WHERE i4.item_producto = p.prod_codigo
              AND YEAR(f4.fact_fecha) = 2012
        ),
        0
    )
) AS porcentaje_de_ventas,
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
ORDER BY MAX(i.item_precio) DESC, p.prod_codigo DESC;


