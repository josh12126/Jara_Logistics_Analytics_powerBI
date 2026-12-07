/* =====================================================
   SINGULAR TEST: SUPPORT TICKET COMPLETENESS

   PURPOSE:
   Ensure that all 467 original support tickets
   are represented in the Snowflake aggregation.

   EXPECTED RESULT:
   Zero records.
===================================================== */

SELECT

    COALESCE(SUM(ticket_count), 0)
        AS actual_ticket_count,

    467 AS expected_ticket_count

FROM {{ ref('stg_support_weekly') }}

HAVING COALESCE(SUM(ticket_count), 0) <> 467