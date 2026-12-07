
{{ config(materialized='table') }}

/* ========================================================
   PROJECT: JARA LOGISTICS CAPSTONE
   MODEL: MART_PARTNER_COST
   LAYER: FINANCIAL MART

   PURPOSE:
   Calculate the correct monthly payment obligation
   for external partner fleet riders.

   BUSINESS RULES:
   - Only partner fleet deliveries qualify.
   - Only successfully delivered jobs qualify.
   - Payment rate is NGN 220 per kilometre.
   - Use corrected and deduplicated delivery records.
   - Identify payments requiring rider verification.

   GRANULARITY:
   One record per reporting month.

======================================================== */


/* ========================================================
   STEP 01: RETRIEVE CLEANED DELIVERY DATA
======================================================== */

-- PURPOSE:
-- Retrieve validated delivery transactions from
-- the staging layer using the dbt ref() function.

-- This ensures the mart uses cleaned data rather
-- than the original raw records.

WITH deliveries AS (

    SELECT *
    FROM {{ ref('stg_deliveries') }}

),


/* ========================================================
   STEP 02: FILTER PAYMENT-ELIGIBLE DELIVERIES
======================================================== */

-- PURPOSE:
-- Identify deliveries that qualify for partner
-- fleet payments.

-- Failed, cancelled and own-fleet deliveries
-- are excluded from the payment calculation.

eligible_deliveries AS (

    SELECT

        delivery_id,

        rider_id,

        fleet,

        status,

        original_distance_km,

        distance_km,

        distance_corrected,

        orphan_rider_flag,

        fleet_mismatch_flag,


        -- Convert delivery timestamps into
        -- monthly reporting periods.

        CAST(
            DATE_TRUNC('month', created_at)
            AS DATE
        ) AS delivery_month,


        -- Apply the contractual payment rate
        -- of NGN 220 per kilometre.

        distance_km * 220
            AS delivery_payment_ngn

    FROM deliveries

    WHERE fleet = 'partner'

      AND status = 'delivered'

),


/* ========================================================
   STEP 03: CALCULATE MONTHLY FINANCIAL METRICS
======================================================== */

-- PURPOSE:
-- Aggregate individual delivery transactions
-- into monthly partner fleet payment obligations.

monthly_summary AS (

    SELECT

        delivery_month,


        -- Count payment-eligible deliveries.

        COUNT(*) AS total_deliveries,


        -- Count distinct recorded rider IDs.
        -- This includes unregistered rider IDs.

        COUNT(DISTINCT rider_id)
            AS distinct_rider_ids,


        -- Calculate total corrected payable distance.

        SUM(distance_km)
            AS total_distance_km,


        -- Calculate total monthly payment obligations.

        SUM(delivery_payment_ngn)
            AS total_partner_cost_ngn,


        -- Count payable deliveries whose distances
        -- were corrected during staging.

        SUM(

            CASE

                WHEN distance_corrected = TRUE

                THEN 1

                ELSE 0

            END

        ) AS corrected_distance_deliveries,


        -- Calculate payment amounts associated
        -- with unregistered riders or fleet mismatches.

        -- These amounts require further verification
        -- before Finance authorizes payment.

        SUM(

            CASE

                WHEN orphan_rider_flag = TRUE
                  OR fleet_mismatch_flag = TRUE

                THEN delivery_payment_ngn

                ELSE 0

            END

        ) AS payment_pending_verification_ngn

    FROM eligible_deliveries

    GROUP BY delivery_month

)


/* ========================================================
   STEP 04: PRESENT FINAL FINANCIAL RESULTS
======================================================== */

-- PURPOSE:
-- Present the monthly payment calculations in
-- a format suitable for financial reporting.

SELECT

    delivery_month,

    total_deliveries,

    distinct_rider_ids,


    -- Round total distance to three decimal places.

    ROUND(total_distance_km, 3)
        AS total_distance_km,


    -- Display the contractual payment rate.

    220 AS payment_rate_ngn,


    -- Round the final payment to two decimal places.

    ROUND(total_partner_cost_ngn, 2)
        AS total_partner_cost_ngn,


    corrected_distance_deliveries,


    -- Display payments requiring investigation.

    ROUND(payment_pending_verification_ngn, 2)
        AS payment_pending_verification_ngn,


    -- Calculate the amount excluding known rider
    -- and fleet classification exceptions.

    ROUND(

        total_partner_cost_ngn
        - payment_pending_verification_ngn,

        2

    ) AS verified_partner_cost_ngn

FROM monthly_summary
