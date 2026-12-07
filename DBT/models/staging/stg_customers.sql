{{ config(materialized='view') }}

/* =====================================================
   PROJECT: JARA LOGISTICS
   MODEL: STG_CUSTOMERS
   LAYER: STAGING

   PURPOSE:
   Clean and standardize customer master data
   without modifying the original raw table.
===================================================== */

SELECT

    -- Convert customer ID to an integer.

    CAST(customer_id AS INTEGER) AS customer_id,

    -- Remove unnecessary spaces from customer names.

    TRIM(full_name) AS full_name,

    -- Standardize city capitalization.

    INITCAP(TRIM(city)) AS city,

    -- Standardize customer tier to lowercase.

    LOWER(TRIM(tier)) AS tier,

    -- Convert signup date to DATE data type.

    CAST(signup_date AS DATE) AS signup_date

-- Retrieve records from the registered dbt source.

FROM {{ source('jara_raw', 'customers') }}