/* ========================================================
   SINGULAR TEST: OCTOBER BANK RECONCILIATION

   PURPOSE:
   Confirm that the corrected October payment
   matches the independent bank payment figure.

   EXPECTED BANK PAYMENT: NGN 773146

   EXPECTED TEST RESULT: PASS
======================================================== */

WITH october_payment AS (

    SELECT

        COUNT(*) AS monthly_records,

        SUM(total_partner_cost_ngn)
            AS calculated_payment_ngn

    FROM {{ ref('mart_partner_cost') }}

    WHERE delivery_month = '2025-10-01'

)

SELECT

    monthly_records,

    calculated_payment_ngn,

    773146 AS expected_bank_payment_ngn,

    calculated_payment_ngn - 773146
        AS reconciliation_difference

FROM october_payment

WHERE monthly_records <> 1

   OR calculated_payment_ngn IS NULL

   OR ABS(calculated_payment_ngn - 773146) > 0.01