/* =====================================================
   SINGULAR TEST: OPERATIONAL RECONCILIATION

   PURPOSE:
   Ensure weekly aggregation and joining have not
   duplicated or lost deliveries or support tickets.

   EXPECTED QUARTERLY TOTALS:
   Deliveries: 3292
   Support tickets: 467
===================================================== */

SELECT

    COALESCE(SUM(total_deliveries), 0)
        AS actual_deliveries,

    COALESCE(SUM(total_support_tickets), 0)
        AS actual_tickets

FROM {{ ref('mart_weekly_operations') }}

HAVING COALESCE(SUM(total_deliveries), 0) <> 3292

    OR COALESCE(SUM(total_support_tickets), 0) <> 467