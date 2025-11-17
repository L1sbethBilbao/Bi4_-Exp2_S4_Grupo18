
/* ============================
   CASO 1: Listado de Trabajadores
   ============================ */

SELECT
    -- Nombre completo en mayúsculas
    UPPER(t.nombre || ' ' || t.appaterno || ' ' || t.apmaterno) AS "Nombre Completo Trabajador",

    -- RUT con puntos y guion
    TO_CHAR(t.numrut,
            'FM99G999G999',
            'NLS_NUMERIC_CHARACTERS='',.'''
    ) || '-' || t.dvrut  AS "RUT Trabajador",

    -- Descripción del tipo de trabajador
    tt.desc_categoria  AS "Tipo Trabajador",

    -- Ciudad del trabajador en mayúsculas
    UPPER(c.nombre_ciudad) AS "Ciudad Trabajador",

    -- Sueldo base con formato $X.XXX.XXX, redondeado a entero
    TO_CHAR(
        ROUND(t.sueldo_base, 0),
        'FM$999G999G999',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) AS "Sueldo Base"
FROM
    trabajador t
    INNER JOIN tipo_trabajador tt
        ON t.id_categoria_t = tt.id_categoria
    INNER JOIN comuna_ciudad   c
        ON t.id_ciudad = c.id_ciudad
WHERE
    t.sueldo_base BETWEEN 650000 AND 3000000
ORDER BY
    UPPER(c.nombre_ciudad) DESC,
    t.sueldo_base ASC;


/* ============================
   CASO 2: Listado de Cajeros
   ============================ */

SELECT
    /* RUT con puntos y guion */
    TO_CHAR(t.numrut,
            'FM99G999G999',
            'NLS_NUMERIC_CHARACTERS='',.'''
    ) || '-' || t.dvrut AS "RUT Trabajador",

    /* Nombre: Nombre con inicial mayúscula + Apellido paterno en mayúsculas */
    INITCAP(t.nombre) || ' ' || UPPER(t.appaterno) AS "Nombre Trabajador",

    /* Cantidad total de tickets vendidos por cajero */
    COUNT(tc.nro_ticket) AS "Total Tickets",

    /* Total vendido: suma de montos de tickets, redondeado y formateado */
    TO_CHAR(
        ROUND(SUM(tc.monto_ticket), 0),
        'FM$999G999G999',
        'NLS_NUMERIC_CHARACTERS='',.'''
    )  AS "Total Vendido",

    /* Comisión total: suma de las comisiones, redondeado y formateado */
    TO_CHAR(
        ROUND(SUM(ct.valor_comision), 0),
        'FM$999G999G999',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) AS "Comisión Total",

    /* Descripción del tipo de trabajador (debe ser CAJERO) */
    tt.desc_categoria  AS "Tipo Trabajador",

    /* Ciudad del trabajador en mayúsculas */
    UPPER(c.nombre_ciudad) AS "Ciudad Trabajador"

FROM
    trabajador        t
    INNER JOIN tipo_trabajador  tt
        ON t.id_categoria_t = tt.id_categoria
    INNER JOIN comuna_ciudad    c
        ON t.id_ciudad = c.id_ciudad
    INNER JOIN tickets_concierto tc
        ON tc.numrut_t = t.numrut
    INNER JOIN comisiones_ticket ct
        ON ct.nro_ticket = tc.nro_ticket

WHERE
    /* Solo trabajadores cuyo tipo es CAJERO */
    tt.desc_categoria = 'CAJERO'

GROUP BY
    t.numrut,
    t.dvrut,
    t.nombre,
    t.appaterno,
    tt.desc_categoria,
    c.nombre_ciudad

HAVING
    /* Solo cajeros cuya suma de montos de tickets sea superior a $50.000 */
    SUM(tc.monto_ticket) > 50000

ORDER BY
    /* Ordenar por el total vendido de forma descendente (valor numérico) */
    SUM(tc.monto_ticket) DESC;
    
    
/* ============================
   CASO 3: Listado de Bonificaciones
   ============================ */

SELECT
    /* RUT del trabajador con puntos y guion */
    TO_CHAR(t.numrut,
            'FM99G999G999',
            'NLS_NUMERIC_CHARACTERS='',.'''
    ) || '-' || t.dvrut AS "RUT Trabajador",

    /* Nombre del trabajador: Nombre + Apellido paterno */
    INITCAP(t.nombre || ' ' || t.appaterno) AS "Trabajador Nombre",

    /* Año de ingreso a la empresa (a partir de fecing) */
    EXTRACT(YEAR FROM t.fecing)AS "Año Ingreso",

    /* Años de antigüedad, calculados con la fecha actual */
    TRUNC(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12) AS "Años Antigüedad",

    /* Número de cargas familiares (puede ser 0) */
    COUNT(af.numrut_carga) AS "Num. Cargas Familiares",

    /* Nombre de la Isapre formateada con mayúscula inicial */
    INITCAP(i.nombre_isapre) AS "Nombre Isapre",

    /* Sueldo base formateado con $ y puntos, redondeado a entero */
    TO_CHAR(
        ROUND(t.sueldo_base, 0),
        'FM$999G999G999',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) AS "Sueldo Base",

    /* Bono Fonasa: 1% del sueldo si la isapre es FONASA, en otro caso 0 */
    TO_CHAR(
        ROUND(
            CASE
                WHEN UPPER(i.nombre_isapre) = 'FONASA'
                     THEN t.sueldo_base * 0.01
                ELSE 0
            END,
            0
        ),
        'FM$999G999G999',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) AS "Bono Fonasa",

    /* Bono por antigüedad: 10% si años <= 10, si no 15% del sueldo */
    TO_CHAR(
        ROUND(
            CASE
                WHEN TRUNC(MONTHS_BETWEEN(SYSDATE, t.fecing) / 12) <= 10
                     THEN t.sueldo_base * 0.10
                ELSE t.sueldo_base * 0.15
            END,
            0
        ),
        'FM$999G999G999',
        'NLS_NUMERIC_CHARACTERS='',.'''
    ) AS "Bono Antigüedad",

    /* Nombre de la AFP */
    INITCAP(a.nombre_afp) AS "Nombre AFP",

    /* Estado civil actual en mayúsculas */
    UPPER(ec.desc_estcivil) AS "Estado Civil"

FROM
    trabajador   t
    /* Cargas familiares: LEFT JOIN para incluir trabajadores sin cargas */
    LEFT JOIN asignacion_familiar af
        ON af.numrut_t = t.numrut
    /* Isapre del trabajador */
    INNER JOIN isapre i
        ON i.cod_isapre = t.cod_isapre
    /* AFP del trabajador */
    INNER JOIN afp a
        ON a.cod_afp = t.cod_afp
    /* Estado civil con su rango de fechas */
    INNER JOIN est_civil es
        ON es.numrut_t = t.numrut
    INNER JOIN estado_civil ec
        ON ec.id_estcivil = es.id_estcivil_est

WHERE
    /* Solo considerar estado civil vigente:
       - sin fecha de término
       - o fecha término posterior a la fecha actual */
    (es.fecter_estcivil IS NULL OR es.fecter_estcivil > SYSDATE)

GROUP BY
    t.numrut,
    t.dvrut,
    t.nombre,
    t.appaterno,
    t.fecing,
    t.sueldo_base,
    i.nombre_isapre,
    a.nombre_afp,
    ec.desc_estcivil

ORDER BY
    /* Orden por RUT ascendente */
    t.numrut ASC;    