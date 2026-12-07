/* =====================================================
   SINGULAR TEST: VALID DELIVERY DISTANCE

   PURPOSE:
   Identify invalid distances remaining after
   the staging transformations.

   BUSINESS RULE:
   A delivery distance must be greater than zero
   and must not exceed 100 kilometres.

   EXPECTED RESULT:
   Zero records.
===================================================== */

SELECT
    delivery_id,
    rider_id,
    fleet,
    original_distance_km,
    distance_km,
    created_at

FROM {{ ref('stg_deliveries') }}

WHERE distance_km <= 0
   OR distance_km > 100
   OR distance_km IS NULL