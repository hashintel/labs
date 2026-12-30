WITH
    -- The optional date columns are absent from some sources, so an empty relation supplies them as NULL.
    source AS (
        SELECT COLUMNS(*)::VARCHAR FROM {{ source('sap', 'vttk') }}
        UNION ALL BY NAME
        SELECT
            NULL::VARCHAR AS "DATBG",
            NULL::VARCHAR AS "DTABF",
            NULL::VARCHAR AS "DATEN",
            NULL::VARCHAR AS "DPTEN"
        WHERE FALSE
    ),

    -- SAP stores an unset date as blank or 00000000.
    dates AS (
        SELECT * REPLACE (
            nullif(nullif(trim("DATBG"), ''), '00000000') AS "DATBG",
            nullif(nullif(trim("DTABF"), ''), '00000000') AS "DTABF",
            nullif(nullif(trim("DATEN"), ''), '00000000') AS "DATEN",
            coalesce(
                nullif(nullif(trim("DPTEN"), ''), '00000000'),
                nullif(nullif(trim("DTTRG"), ''), '00000000')
            ) AS "DPTEN"
        ) FROM source
    )

SELECT
    regexp_replace(trim("TKNUM"), '^0+(.)', '\1') AS "TKNUM",
    "ROUTE",
    CASE WHEN regexp_matches("DATBG", '^[0-9]{8}$')
            THEN substr("DATBG", 1, 4) || '-' || substr("DATBG", 5, 2) || '-' || substr("DATBG", 7, 2)
        ELSE "DATBG"
    END AS "DATBG",
    CASE WHEN regexp_matches("DTABF", '^[0-9]{8}$')
            THEN substr("DTABF", 1, 4) || '-' || substr("DTABF", 5, 2) || '-' || substr("DTABF", 7, 2)
        ELSE "DTABF"
    END AS "DTABF",
    CASE WHEN regexp_matches("DATEN", '^[0-9]{8}$')
            THEN substr("DATEN", 1, 4) || '-' || substr("DATEN", 5, 2) || '-' || substr("DATEN", 7, 2)
        ELSE "DATEN"
    END AS "DATEN",
    CASE WHEN regexp_matches("DPTEN", '^[0-9]{8}$')
            THEN substr("DPTEN", 1, 4) || '-' || substr("DPTEN", 5, 2) || '-' || substr("DPTEN", 7, 2)
        ELSE "DPTEN"
    END AS "DPTEN",
    cast(NULL AS VARCHAR) AS "ERNAM",
    CASE WHEN regexp_matches(trim("ERDAT"), '^[0-9]{8}$')
            THEN substr(trim("ERDAT"), 1, 4) || '-' || substr(trim("ERDAT"), 5, 2) || '-' || substr(trim("ERDAT"), 7, 2)
        ELSE nullif(trim("ERDAT"), '')
    END AS "ERDAT"
FROM dates
WHERE "TKNUM" IS NOT NULL AND trim("TKNUM") != ''
