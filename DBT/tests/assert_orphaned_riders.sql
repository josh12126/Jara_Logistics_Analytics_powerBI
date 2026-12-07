{{ config(severity='warn') }}

/* =====================================================
   SINGULAR TEST: ORPHANED RIDER RECORDS

   PURPOSE:
   Identify deliveries assigned to riders who
   do not exist in the rider master table.

   BUSINESS IMPORTANCE:
   Payments associated with unregistered riders
   require additional financial verification.

   EXPECTED FINDING:
   Four orphaned rider records, subject to
   final staging validation.

   SEVERITY:
   Warning because the records are retained
   for investigation and reconciliation.
===================================================== */

SELECT
    delivery_id,
    rider_id,
    fleet,
    distance_km,
    status,
    created_at

FROM {{ ref('stg_deliveries') }}

WHERE orphan_rider_flag = TRUE