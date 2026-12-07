/* =====================================================
   SINGULAR TEST: VALID SUPPORT TICKET COUNTS

   PURPOSE:
   Ensure aggregated ticket counts are positive
   and not missing.
===================================================== */

SELECT *

FROM {{ ref('stg_support_weekly') }}

WHERE ticket_count <= 0
   OR ticket_count IS NULL