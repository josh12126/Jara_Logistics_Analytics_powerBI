

/* =====================================================
   MODEL: STG_RIDERS
   LAYER: STAGING

   PURPOSE:
   Standardize rider master data and fleet
   classifications for financial analysis.
===================================================== */


-- STEP 1: Retrieve the original rider records.

WITH source_data AS (

    SELECT *
    FROM {{ source('jara_raw', 'riders') }}

),


-- STEP 2: Standardize rider attributes.

cleaned AS (

    SELECT

        -- Convert rider ID into an integer.
        CAST(rider_id AS INTEGER) AS rider_id,

        -- Remove unnecessary spaces from names.
        TRIM(rider_name) AS rider_name,

        -- Standardize vehicle classifications.
        LOWER(TRIM(vehicle_type)) AS vehicle_type,

        -- Standardize own and partner fleet values.
        LOWER(TRIM(fleet)) AS fleet,

        -- Standardize rider base city.
        INITCAP(TRIM(base_city)) AS base_city,

        -- Convert employment start date.
        CAST(joined_date AS DATE) AS joined_date

    FROM source_data

)


-- STEP 3: Return standardized rider records.

SELECT *
FROM cleaned
