-- CASO 1: LISTADO DE TRABAJADORES.
SELECT
    -- Nombre completo
    UPPER(t.nombre || ' ' || t.appaterno || ' ' || t.apmaterno)
        AS "Nombre Completo Trabajador",
     
    -- Formato run trabajador    
    LTRIM(TO_CHAR(t.numrut, '99G999G999')) || '-' || t.dvrut
        AS "RUT Trabajador",
    
    -- Tipo de trabajador desde la tabla tipos    
    UPPER(NVL(tt.desc_categoria, 'SIN TIPO'))
        AS "Tipo Trabajador",
    
    -- Ciudad del trabajador   
    UPPER(c.nombre_ciudad)
        AS "Ciudad Trabajador",
        
    -- Sueldo base redondeado y formato indicado en la rúbrica
    TO_CHAR(ROUND(NVL(t.sueldo_base, 0)), 'L9g999G999')
        AS "Sueldo Base"

-- JOINS
FROM trabajador t
     JOIN tipo_trabajador tt    ON t.id_categoria_t     = tt.id_categoria
     JOIN comuna_ciudad c       ON t.id_ciudad          = c.id_ciudad
     
-- Restricción de datos: sueldos entre $650.000 y $3.000.000CLP
WHERE ROUND(NVL(t.sueldo_base, 0)) BETWEEN 650000 AND 3000000

ORDER BY
        UPPER(c.nombre_ciudad) DESC,
        ROUND(NVL(t.sueldo_base, 0)) ASC;
        
-- CASO 2: LISTADO DE CAJEROS.
SELECT
    -- Formato run trabajador
    LTRIM(TO_CHAR(t.numrut, '99G999G999')) || '-' || t.dvrut
        AS "RUT Trabajador",
        
    -- Nombre completo   
    UPPER(t.nombre || ' ' || t.appaterno || ' ' || t.apmaterno)
        AS "Nombre Completo Trabajador",
        
    -- Cantidad de tickets vendidos por trabajador
    COUNT(*)
        AS "Total Tickets",
        
    -- Total vendido, redondeado y con formato indicado en la rúbrica
    TO_CHAR(ROUND(NVL(SUM(tc.monto_ticket), 0)), 'L9G999G999')
        AS "Total Vendido",
        
    -- Comisión total, redondeada y con formato indicado en la rúbrica
    TO_CHAR(ROUND(NVL(SUM(ct.valor_comision), 0)), 'L9G999G999')
        AS "Comision Total",
        
    -- Tipo de trabajador
    UPPER(tt.desc_categoria)
        AS "Tipo Trabajador",
        
    -- Ciudad del trabajador
    UPPER(c.nombre_ciudad)
        AS "Ciudad Trabajador"
        
-- JOINS
FROM trabajador t
     JOIN tipo_trabajador tt    ON t.id_categoria_t     = tt.id_categoria
     JOIN comuna_ciudad c       ON t.id_ciudad          = c.id_ciudad
     JOIN tickets_concierto tc  ON tc.numrut_t          = t.numrut
     JOIN comisiones_ticket ct  ON ct.nro_ticket        = tc.nro_ticket

-- Sólo trabajadores con rol 'cajero'
GROUP BY
        t.numrut, t.dvrut,
        t.nombre, t.appaterno, t.apmaterno,
        tt.desc_categoria, c.nombre_ciudad
        
-- Sólo quienes superan los $50.000 en total vendido
HAVING ROUND(NVL(SUM(tc.monto_ticket), 0)) > 50000

-- Ordenar por 'total vendido' descendente
ORDER BY ROUND(NVL(SUM(tc.monto_ticket), 0)) DESC;

-- CASO 3: LISTADO DE BONIFICACIONES.
SELECT
    -- Formato run trabajador
    LTRIM(TO_CHAR(t.numrut, '99G999G999')) || '-' || t.dvrut
        AS "RUT Trabajador",
        
    -- Nombre y sólo apellido paterno
    INITCAP(t.nombre || ' ' || t.appaterno)
        AS "Trabajador nombre",
        
    -- Año de ingreso
    EXTRACT(YEAR FROM t.fecing)
        AS "Año Ingreso",
        
    -- Años de antigüedad a la fecha
    TRUNC(MONTHS_BETWEEN(TRUNC(SYSDATE), t.fecing) / 12)
        AS "Años Antigüedad",
        
    -- Número de cargas familiares por trabajador
    NVL(COUNT(af.numrut_carga) , 0)
        AS "Num. Cargas Familiares",
        
    -- Nombre Isapre
    LPAD(INITCAP(LOWER(i.nombre_isapre)), 15, ' ')
        AS "Nombre Isapre",
        
    -- Sueldo base formateado y redondeado
    TO_CHAR(ROUND(NVL(t.sueldo_base, 0)), 'L9G999G999')
        AS "Sueldo Base",
        
    -- Bono Fonasa: 1% del sueldo en caso de ser Fonasa, en caso contrario, es 0
    TO_CHAR(
        ROUND(
            CASE WHEN UPPER(i.nombre_isapre) = 'FONASA'
                 THEN NVL(t.sueldo_base, 0) * 0.01
                 ELSE 0
            END
        ),
        'L9G999G999'
    )   AS "Bono Fonasa",
    
    -- Bono Antigüedad:
    TO_CHAR(
        ROUND(
            CASE
                WHEN TRUNC(MONTHS_BETWEEN(TRUNC(SYSDATE), t.fecing) / 12) <= 10
                     THEN NVL(t.sueldo_base, 0) * 0.10
                ELSE NVL(t.sueldo_base, 0) * 0.15
            END
        ),
        'L9G999G999'
    )   AS "Bono Antigüedad",
    
    -- Nombre AFP y estado civil
    INITCAP(LOWER(a.nombre_afp))
        AS "Nombre AFP",
    UPPER(ecv.desc_estcivil)
        AS "Estado Civil"
        
-- JOINS
FROM trabajador t
     JOIN isapre i          ON i.cod_isapre         = t.cod_isapre
     JOIN afp a             ON a.cod_afp            = t.cod_afp
     LEFT JOIN asignacion_familiar af
                            ON af.numrut_t          = t.numrut
     JOIN est_civil e       ON e.numrut_t           = t.numrut
     JOIN estado_civil ecv  ON ecv.id_estcivil      = e.id_estcivil_est
     
-- Estado civil vigente
WHERE (e.fecter_estcivil IS NULL
       OR e.fecter_estcivil > TRUNC(SYSDATE))
       
-- Para contar cargas familiares
GROUP BY
        t.numrut, t.dvrut,
        t.nombre, t.appaterno,
        t.fecing,
        i.nombre_isapre,
        t.sueldo_base,
        a.nombre_afp,
        ecv.desc_estcivil
        
-- Orden por run ascendente
ORDER BY LTRIM(TO_CHAR(t.numrut, '99G999G999')) || '-' || t.dvrut ASC;