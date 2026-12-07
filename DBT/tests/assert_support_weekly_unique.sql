/* =====================================================
   SINGULAR TEST: WEEKLY AGGREGATION UNIQUENESS

   PURPOSE:
   Prevent duplicate weekly category records
   from inflating support ticket totals.
===================================================== */

SELECT

    week_start,

    category,

    COUNT(*) AS number_of_records

FROM {{ ref('stg_support_weekly') }}

GROUP BY week_start, category

HAVING COUNT(*) > 1