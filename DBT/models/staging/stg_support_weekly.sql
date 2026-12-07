
{{ config(materialized='view') }}

/* =====================================================
   PROJECT: JARA LOGISTICS CAPSTONE
   MODEL: STG_SUPPORT_WEEKLY
   LAYER: STAGING

   PURPOSE:
   Standardize support ticket data imported
   from MongoDB into Snowflake.

   GRANULARITY:
   One record per reporting week and category.
===================================================== */

SELECT

    -- Convert the reporting week into a DATE.

    CAST(week_start AS DATE)
        AS week_start,


    -- Standardize complaint category values.

    LOWER(TRIM(category))
        AS category,


    -- Ensure ticket counts are numeric.

    CAST(ticket_count AS INTEGER)
        AS ticket_count


-- Reference the registered MongoDB aggregation source.

FROM {{ source('jara_raw', 'support_weekly') }}
