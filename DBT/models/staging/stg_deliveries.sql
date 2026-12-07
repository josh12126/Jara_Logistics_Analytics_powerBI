
/* =====================================================
   MODEL: STG_DELIVERIES
   LAYER: STAGING

   PURPOSE:
   Clean quarterly delivery records and resolve
   defects affecting partner fleet payments.

   BUSINESS RULES:
   1. Each delivery should appear only once.
   2. Delivery statuses must be standardized.
   3. Abnormal distances must be investigated.
   4. Missing relationships must remain visible.
   5. Original distance values must be preserved.
===================================================== */


-- STEP 1: Retrieve original delivery records.

WITH source_data AS (

    SELECT *
    FROM {{ source('jara_raw', 'deliveries') }}

),


-- STEP 2: Remove exact duplicate records.
-- Profiling identified nine excess duplicate rows.

deduplicated AS (

    SELECT DISTINCT *
    FROM source_data

),


-- STEP 3: Apply data cleaning rules.

cleaned AS (

    SELECT

        CAST(delivery_id AS INTEGER) AS delivery_id,

        CAST(customer_id AS INTEGER) AS customer_id,

        CAST(rider_id AS INTEGER) AS rider_id,

        INITCAP(TRIM(pickup_city)) AS pickup_city,

        -- Preserve the original distance for auditing.

        CAST(distance_km AS NUMBER(18,3))
            AS original_distance_km,


        /* =============================================
           DISTANCE UNIT CORRECTION

           Profiling identified abnormal distances
           affecting the partner fleet between
           November 17 and November 23, 2025.

           Evidence suggests that metres were stored
           as kilometres during this period.

           Divide affected distances by 1000.

           Do not apply the correction to unrelated
           fleets or future delivery dates.
        ============================================= */

        CAST(

            CASE

                WHEN LOWER(TRIM(fleet)) = 'partner'

                    AND created_at >= '2025-11-17'

                    AND created_at < '2025-11-24'

                    AND distance_km > 100

                THEN distance_km / 1000.0

                ELSE distance_km

            END

        AS NUMBER(18,3)) AS distance_km,


        -- Flag records affected by distance correction.

        CASE

            WHEN LOWER(TRIM(fleet)) = 'partner'

                AND created_at >= '2025-11-17'

                AND created_at < '2025-11-24'

                AND distance_km > 100

            THEN TRUE

            ELSE FALSE

        END AS distance_corrected,


        -- Standardize delivery fee data type.

        CAST(delivery_fee AS NUMBER(18,2))
            AS delivery_fee,


        -- Preserve the original delivery status.

        status AS original_status,


        /* =============================================
           STATUS STANDARDIZATION

           Delivered becomes delivered.
           Failed becomes failed.
           completed becomes delivered.

           The completed-to-delivered mapping is
           supported by the October reconciliation
           but remains a business assumption.
        ============================================= */

        CASE

            WHEN LOWER(TRIM(status)) = 'completed'

            THEN 'delivered'

            ELSE LOWER(TRIM(status))

        END AS status,


        -- Standardize fleet classification.

        LOWER(TRIM(fleet)) AS fleet,


        -- Standardize delivery timestamp.

        CAST(created_at AS TIMESTAMP_NTZ)
            AS created_at

    FROM deduplicated

),


-- STEP 4: Retrieve standardized rider records.

riders AS (

    SELECT *
    FROM {{ ref('stg_riders') }}

),


-- STEP 5: Retrieve standardized customer records.

customers AS (

    SELECT *
    FROM {{ ref('stg_customers') }}

),


/* =====================================================
   STEP 6: VALIDATE CUSTOMER AND RIDER RELATIONSHIPS

   LEFT JOIN preserves all delivery transactions,
   including deliveries with missing or orphaned IDs.

   INNER JOIN would silently remove unmatched
   deliveries and could understate partner payments.
===================================================== */

validated AS (

    SELECT

        d.*,

        -- Include rider information.

        r.rider_name,

        r.vehicle_type,

        r.fleet AS registered_fleet,

        -- Identify missing customer relationships.

        CASE

            WHEN d.customer_id IS NULL

            THEN TRUE

            ELSE FALSE

        END AS missing_customer_flag,


        -- Identify non-NULL customer IDs that
        -- do not exist in the customer master table.

        CASE

            WHEN d.customer_id IS NOT NULL
                AND c.customer_id IS NULL

            THEN TRUE

            ELSE FALSE

        END AS orphan_customer_flag,


        -- Identify unregistered rider IDs.

        CASE

            WHEN r.rider_id IS NULL

            THEN TRUE

            ELSE FALSE

        END AS orphan_rider_flag,


        -- Identify inconsistent fleet classification.

        CASE

            WHEN r.rider_id IS NOT NULL
                AND d.fleet <> r.fleet

            THEN TRUE

            ELSE FALSE

        END AS fleet_mismatch_flag

    FROM cleaned AS d

    LEFT JOIN riders AS r
        ON d.rider_id = r.rider_id

    LEFT JOIN customers AS c
        ON d.customer_id = c.customer_id

)


-- STEP 7: Return cleaned and validated deliveries.

SELECT *
FROM validated
