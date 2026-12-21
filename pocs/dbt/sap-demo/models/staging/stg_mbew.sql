SELECT
    "MATNR",
    "BWKEY",
    '' AS "BWTAR",
    "BKLAS",
    "VPRSV",
    upper(trim("WAERS")) AS "WAERS",
    "STPRS",
    "VERPR",
    "PEINH"
FROM (SELECT COLUMNS(*)::VARCHAR FROM {{ source('sap', 'mbew') }})
WHERE "MATNR" IS NOT NULL AND trim("MATNR") != ''
