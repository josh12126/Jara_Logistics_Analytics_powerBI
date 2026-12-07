
{{ config(materialized='table') }}

/* =====================================================
   PROJECT: JARA LOGISTICS CAPSTONE
   MODEL: MART_WEEKLY_OPERATIONS
   LAYER: ANALYTICAL MART

   PURPOSE:
   Combine delivery performance with weekly customer
   support ticket counts imported from MongoDB.

   BUSINESS QUESTION:
   Why did customer complaints increase in November
   despite relatively stable delivery volumes?

   GRANULARITY:
   One record per reporting week.
===================================================== */


/* =====================================================
   STEP 01: AGGREGATE WEEKLY DELIVERY PERFORMANCE
===================================================== */

WITH weekly_deliveries AS (

    SELECT

        -- Calculate Monday as the first day of each week.
        -- DAYOFWEEKISO ensures consistent week boundaries.

        DATEADD(
            day,
            1 - DAYOFWEEKISO(created_at),
            CAST(created_at AS DATE)
        ) AS week_start,


        -- Count all cleaned delivery transactions.

        COUNT(*) AS total_deliveries,


        -- Count successfully delivered jobs.

        COUNT_IF(status = 'delivered')
            AS successful_deliveries,


        -- Count failed delivery transactions.

        COUNT_IF(status = 'failed')
            AS failed_deliveries,


        -- Count cancelled delivery transactions.

        COUNT_IF(status = 'cancelled')
            AS cancelled_deliveries,


        -- Count all partner fleet transactions.

        COUNT_IF(fleet = 'partner')
            AS partner_deliveries,


        -- Count failed partner fleet transactions.

        COUNT_IF(
            fleet = 'partner'
            AND status = 'failed'
        ) AS partner_failed_deliveries,


        -- Count all own-fleet transactions.

        COUNT_IF(fleet = 'own')
            AS own_deliveries,


        -- Count failed own-fleet transactions.

        COUNT_IF(
            fleet = 'own'
            AND status = 'failed'
        ) AS own_failed_deliveries


    FROM {{ ref('stg_deliveries') }}

    GROUP BY 1

),


/* =====================================================
   STEP 02: AGGREGATE WEEKLY SUPPORT TICKET METRICS
===================================================== */

weekly_support AS (

    SELECT

        week_start,


        -- Calculate total weekly support tickets.

        SUM(ticket_count)
            AS total_support_tickets,


        -- Count complaints concerning late deliveries.

        SUM(
            CASE
                WHEN category = 'late_delivery'
                THEN ticket_count
                ELSE 0
            END
        ) AS late_delivery_tickets,


        -- Count complaints concerning failed deliveries.

        SUM(
            CASE
                WHEN category = 'delivery_failed'
                THEN ticket_count
                ELSE 0
            END
        ) AS failed_delivery_tickets,


        -- Count complaints concerning damaged items.

        SUM(
            CASE
                WHEN category = 'damaged_item'
                THEN ticket_count
                ELSE 0
            END
        ) AS damaged_item_tickets,


        -- Count refund requests.

        SUM(
            CASE
                WHEN category = 'refund_request'
                THEN ticket_count
                ELSE 0
            END
        ) AS refund_request_tickets,


        -- Count complaints about rider conduct.

        SUM(
            CASE
                WHEN category = 'rider_conduct'
                THEN ticket_count
                ELSE 0
            END
        ) AS rider_conduct_tickets,


        -- Count complaints about incorrect addresses.

        SUM(
            CASE
                WHEN category = 'wrong_address'
                THEN ticket_count
                ELSE 0
            END
        ) AS wrong_address_tickets


    FROM {{ ref('stg_support_weekly') }}

    GROUP BY week_start

),


/* =====================================================
   STEP 03: COMBINE DELIVERY AND SUPPORT DATA

   FULL OUTER JOIN preserves all reporting weeks,
   including weeks without deliveries or tickets.

   COALESCE replaces missing numerical metrics
   with zero.
===================================================== */

combined AS (

    SELECT

        COALESCE(d.week_start, s.week_start)
            AS week_start,

        COALESCE(d.total_deliveries, 0)
            AS total_deliveries,

        COALESCE(d.successful_deliveries, 0)
            AS successful_deliveries,

        COALESCE(d.failed_deliveries, 0)
            AS failed_deliveries,

        COALESCE(d.cancelled_deliveries, 0)
            AS cancelled_deliveries,

        COALESCE(d.partner_deliveries, 0)
            AS partner_deliveries,

        COALESCE(d.partner_failed_deliveries, 0)
            AS partner_failed_deliveries,

        COALESCE(d.own_deliveries, 0)
            AS own_deliveries,

        COALESCE(d.own_failed_deliveries, 0)
            AS own_failed_deliveries,

        COALESCE(s.total_support_tickets, 0)
            AS total_support_tickets,

        COALESCE(s.late_delivery_tickets, 0)
            AS late_delivery_tickets,

        COALESCE(s.failed_delivery_tickets, 0)
            AS failed_delivery_tickets,

        COALESCE(s.damaged_item_tickets, 0)
            AS damaged_item_tickets,

        COALESCE(s.refund_request_tickets, 0)
            AS refund_request_tickets,

        COALESCE(s.rider_conduct_tickets, 0)
            AS rider_conduct_tickets,

        COALESCE(s.wrong_address_tickets, 0)
            AS wrong_address_tickets


    FROM weekly_deliveries AS d

    FULL OUTER JOIN weekly_support AS s

        ON d.week_start = s.week_start

)


/* =====================================================
   STEP 04: CALCULATE OPERATIONAL KPIs

   PURPOSE:
   Calculate performance indicators for Operations.

   NULLIF prevents division-by-zero errors.
===================================================== */

SELECT

    *,


    -- Calculate overall delivery failure rate.

    ROUND(

        failed_deliveries * 100.0

        / NULLIF(total_deliveries, 0),

        2

    ) AS overall_failure_rate_pct,


    -- Calculate partner fleet failure rate.

    ROUND(

        partner_failed_deliveries * 100.0

        / NULLIF(partner_deliveries, 0),

        2

    ) AS partner_failure_rate_pct,


    -- Calculate own-fleet failure rate.

    ROUND(

        own_failed_deliveries * 100.0

        / NULLIF(own_deliveries, 0),

        2

    ) AS own_failure_rate_pct,


    -- Calculate customer support tickets
    -- per 100 delivery transactions.

    ROUND(

        total_support_tickets * 100.0

        / NULLIF(total_deliveries, 0),

        2

    ) AS tickets_per_100_deliveries


FROM combined
