-- Only orders with an eligible item belong to this integration.
WITH
    orders AS (
        SELECT
            * REPLACE (
                regexp_replace(trim(vbeln), '^0+(.)', '\1') AS vbeln,
                regexp_replace(trim(kunnr), '^0+(.)', '\1') AS kunnr
            )
        FROM {{ ref('stg_vbak') }}
    )

SELECT DISTINCT ON (vbeln)
    -- Keep the original columns for downstream models that join on these keys.
    orders.*,
    orders.vbeln AS "sales-order-number",
    orders.auart AS "sales-document-type",
    orders.vkorg AS "sales-organization",
    orders.vtweg AS "distribution-channel",
    orders.spart AS "division",
    orders.bstnk AS "customer-reference",
    orders.waerk AS "currency-code",
    orders.netwr AS "net-value",
    orders.audat AS "order-date",
    orders.vdatu AS "requested-delivery-date"
FROM orders
SEMI JOIN {{ ref('cp_vbap_keys') }} USING (vbeln)
ORDER BY vbeln ASC, erdat DESC, kunnr ASC, netwr ASC, waerk ASC, auart ASC, vdatu ASC
