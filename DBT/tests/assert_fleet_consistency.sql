/* =====================================================
   SINGULAR TEST: FLEET CONSISTENCY

   PURPOSE:
   Confirm that delivery fleet classifications
   match the registered fleet of each rider.

   BUSINESS IMPORTANCE:
   Prevent own-fleet riders from being incorrectly
   included in external partner payment calculations.

   EXPECTED RESULT:
   Zero records.
===================================================== */

SELECT
    delivery_id,
    rider_id,
    fleet,
    registered_fleet

FROM {{ ref('stg_deliveries') }}

WHERE fleet_mismatch_flag = TRUE