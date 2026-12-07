{{ config(severity='warn') }}

/* =====================================================
   SINGULAR TEST: RAW DISTANCE MONITORING

   PURPOSE:
   Detect unrealistic delivery distances directly
   in the raw source data.

   BUSINESS IMPORTANCE:
   Alert the data team before abnormal distances
   generate incorrect partner fleet payments.

   EXPECTED HISTORICAL FINDING:
   107 abnormal raw records.

   SEVERITY:
   Warning because the historical data contains
   known defects addressed in the staging layer.
===================================================== */

SELECT
    delivery_id,
    rider_id,
    fleet,
    distance_km,
    created_at

FROM {{ source('jara_raw', 'deliveries') }}

WHERE distance_km > 100
   OR distance_km <= 0
   OR distance_km IS NULL