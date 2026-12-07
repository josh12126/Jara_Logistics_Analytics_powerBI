

/* =============================================================

   PROJECT: JARA LOGISTICS CAPSTONE PROJECT

   PROJECT TITLE: PARTNER FLEET COST RECONCILIATION

   PHASE: RAW DATA PROFILING

   PLATFORM: SNOWFLAKE

   OBJECTIVES:
   1. Validate raw data ingestion.
   2. Identify duplicate delivery records.
   3. Identify missing values.
   4. Identify orphaned records.
   5. Investigate inconsistent delivery statuses.
   6. Identify abnormal delivery distances.
   7. Investigate the November financial discrepancy.
   8. Investigate operational performance.
   9. Establish data cleaning rules for dbt.

   IMPORTANT:
   Profiling queries are read-only; setup DDL creates objects.
   Do not delete, update or clean the raw data.

============================================================= */

CREATE DATABASE IF NOT EXISTS JARA_LOGISTICS;

USE DATABASE JARA_LOGISTICS;

CREATE SCHEMA IF NOT EXISTS JARA_LOGISTICS.RAW;

USE SCHEMA JARA_LOGISTICS.RAW;

-- =====================================================
-- STEP 1: VALIDATE DATA INGESTION
-- =====================================================

-- PURPOSE:
-- Confirm that all records from the original CSV files
-- have been successfully imported into Snowflake.

-- BUSINESS IMPORTANCE:
-- Missing or duplicated records during ingestion
-- could result in incorrect financial calculations.

SELECT
    'DELIVERIES_Q4' AS table_name,
    COUNT(*) AS row_count
FROM DELIVERIES_Q4

UNION ALL

SELECT
    'RIDERS',
    COUNT(*)
FROM RIDERS

UNION ALL

SELECT
    'CUSTOMERS_T',
    COUNT(*)
FROM CUSTOMERS_T;

/* =============================================================
   STEP 02: PREVIEW THE RAW DATASETS
============================================================= */

-- PURPOSE:
-- Understand the structure and contents of each dataset
-- before performing detailed data profiling.

-- LIMIT 10 restricts the output to ten sample records.

-- Preview delivery transactions.

SELECT *
FROM DELIVERIES_Q4
LIMIT 10;

-- Preview rider information.

SELECT *
FROM RIDERS
LIMIT 10;

-- Preview customer information.

SELECT *
FROM CUSTOMERS_T
LIMIT 10;

/* =============================================================
   STEP 03: CHECK DELIVERY ID UNIQUENESS
============================================================= */

-- PURPOSE:
-- Determine whether every delivery has a unique delivery ID.

-- COUNT(*) counts all records.
-- COUNT(DISTINCT delivery_id) counts unique delivery IDs.
-- The difference identifies excess duplicate records.

-- BUSINESS IMPORTANCE:
-- Duplicate deliveries could result in riders receiving
-- multiple payments for the same delivery.

SELECT
    COUNT(*) AS total_records,

    COUNT(DISTINCT delivery_id) AS unique_deliveries,

    COUNT(delivery_id) -
        COUNT(DISTINCT delivery_id) AS duplicate_records,

    COUNT(*) -
        COUNT(delivery_id) AS missing_delivery_ids

FROM DELIVERIES_Q4;

-- Inspect column names and data types.

DESCRIBE TABLE DELIVERIES_Q4;

DESCRIBE TABLE RIDERS;

DESCRIBE TABLE CUSTOMERS_T;

/*
EXPECTED FINDINGS:

Total records:         3301
Unique delivery IDs:   3292
Excess duplicate rows:    9
Missing delivery IDs:    0

PROPOSED ACTION:
Investigate duplicate records before removing them
in the dbt staging layer.
*/

/* =============================================================
   STEP 04: IDENTIFY SPECIFIC DUPLICATE DELIVERY IDS
============================================================= */

-- PURPOSE:
-- Identify the actual delivery IDs that appear
-- more than once in the dataset.

-- GROUP BY groups records with the same delivery ID.
-- HAVING COUNT(*) > 1 returns only duplicated IDs.

SELECT
    delivery_id,
    COUNT(*) AS number_of_occurrences
FROM DELIVERIES_Q4
GROUP BY delivery_id
HAVING COUNT(*) > 1
ORDER BY number_of_occurrences DESC;

-- Retrieve the complete records associated with
-- the duplicate delivery IDs.

-- The subquery identifies duplicated delivery IDs.
-- The outer query retrieves all associated records.

SELECT *
FROM DELIVERIES_Q4
WHERE delivery_id IN (

    SELECT delivery_id
    FROM DELIVERIES_Q4
    GROUP BY delivery_id
    HAVING COUNT(*) > 1

)
ORDER BY delivery_id, created_at;

/*
BUSINESS IMPORTANCE:

This investigation helps determine whether the duplicate
records contain identical or conflicting information.
*/

/* =============================================================
   STEP 05: IDENTIFY EXACT AND CONFLICTING DUPLICATES
============================================================= */

-- PURPOSE:
-- Determine whether duplicated delivery records are
-- completely identical or contain different information.

-- SELECT DISTINCT removes completely identical rows
-- from the query result without modifying the raw table.

-- CTE means Common Table Expression.
-- It creates a temporary named result set that can
-- be referenced within the same SQL statement.

WITH distinct_rows AS (

    SELECT DISTINCT *
    FROM DELIVERIES_Q4

)

SELECT

    (SELECT COUNT(*) FROM DELIVERIES_Q4)
        - COUNT(*) AS exact_duplicate_records,

    COUNT(*) -
        COUNT(DISTINCT delivery_id) AS remaining_duplicates

FROM distinct_rows;

/*
EXPECTED FINDINGS:

Exact duplicate records: 9
Remaining duplicates:   0

PROPOSED CLEANING RULE:

Use SELECT DISTINCT in the dbt staging model
to eliminate exact duplicate records.

If conflicting records are discovered, investigate
them before choosing which record to retain.
*/

/* =============================================================
   STEP 06: IDENTIFY MISSING VALUES
============================================================= */

-- PURPOSE:
-- Identify NULL values across all delivery columns.

-- COUNT(*) counts all rows.
-- COUNT(column_name) counts only non-NULL values.

-- Subtracting the non-NULL count from the total
-- identifies the number of missing values.

SELECT

    COUNT(*) - COUNT(delivery_id)
        AS missing_delivery_id,

    COUNT(*) - COUNT(customer_id)
        AS missing_customer_id,

    COUNT(*) - COUNT(rider_id)
        AS missing_rider_id,

    COUNT(*) - COUNT(pickup_city)
        AS missing_pickup_city,

    COUNT(*) - COUNT(distance_km)
        AS missing_distance,

    COUNT(*) - COUNT(delivery_fee)
        AS missing_delivery_fee,

    COUNT(*) - COUNT(status)
        AS missing_status,

    COUNT(*) - COUNT(fleet)
        AS missing_fleet,

    COUNT(*) - COUNT(created_at)
        AS missing_created_at

FROM DELIVERIES_Q4;

/*
EXPECTED FINDINGS:

Missing customer IDs: 6
Other missing delivery values: 0

BUSINESS IMPORTANCE:

Missing values could affect reporting, customer
relationships and payment calculations.
*/

/* =============================================================
   STEP 07: INVESTIGATE MISSING AND ORPHANED CUSTOMERS
============================================================= */

-- PURPOSE:
-- Identify deliveries with missing customer IDs
-- and deliveries referencing nonexistent customers.

-- First, retrieve records with missing customer IDs.

SELECT *
FROM DELIVERIES_Q4
WHERE customer_id IS NULL;

-- Next, identify non-NULL customer IDs that do not
-- exist in the customer master table.

-- LEFT JOIN retains all delivery records,
-- including records without matching customers.

-- d represents the DELIVERIES_Q4 table.
-- c represents the CUSTOMERS_T table.

SELECT
    d.delivery_id,
    d.customer_id,
    d.rider_id,
    d.fleet,
    d.distance_km,
    d.status,
    d.created_at
FROM DELIVERIES_Q4 AS d

LEFT JOIN CUSTOMERS_T AS c
    ON d.customer_id = c.customer_id

WHERE d.customer_id IS NOT NULL
  AND c.customer_id IS NULL;

/*
ACTUAL PROFILING FINDINGS:

Orphaned customer records: 0

RESULT: PASSED

All non-NULL customer IDs in DELIVERIES_Q4
have matching records in CUSTOMERS_T.

BUSINESS IMPACT:
No broken customer relationships were identified
among deliveries with non-NULL customer IDs.

RECOMMENDED ACTION:
No correction is required for orphaned customer IDs.

Missing customer IDs will be handled separately
in the dbt staging layer.
*/

/* =============================================================
   STEP 08: VALIDATE DIMENSION TABLE PRIMARY KEYS
============================================================= */

-- PURPOSE:
-- Confirm that rider IDs and customer IDs are unique
-- within their respective dimension tables.

-- Duplicate dimension keys could multiply records
-- when joining them to the deliveries table.

-- Check rider IDs.

SELECT
    rider_id,
    COUNT(*) AS number_of_occurrences
FROM RIDERS
GROUP BY rider_id
HAVING COUNT(*) > 1
    OR rider_id IS NULL;

-- Check customer IDs.

SELECT
    customer_id,
    COUNT(*) AS number_of_occurrences
FROM CUSTOMERS_T
GROUP BY customer_id
HAVING COUNT(*) > 1
    OR customer_id IS NULL;

/*
EXPECTED FINDINGS:

Both queries return zero records.

This confirms that the dimension keys are unique
and not NULL.
*/

/*
EXPECTED FINDINGS:

Missing customer IDs: 6
Non-NULL orphaned customer IDs: 0

PROPOSED CLEANING RULE:

Retain deliveries with missing customer IDs and
flag them for investigation.

A missing customer ID does not necessarily mean
that the rider did not complete the delivery.
*/

/* =============================================================
   STEP 9: IDENTIFY ORPHANED RIDER RECORDS
============================================================= */

-- PURPOSE:
-- Identify delivery records referencing rider IDs
-- that do not exist in the RIDERS master table.

-- LEFT JOIN is used instead of INNER JOIN because
-- INNER JOIN would exclude unmatched delivery records.

SELECT
    d.delivery_id,
    d.rider_id,
    d.customer_id,
    d.fleet,
    d.distance_km,
    d.status,
    d.created_at

FROM DELIVERIES_Q4 AS d

LEFT JOIN RIDERS AS r
    ON d.rider_id = r.rider_id

WHERE r.rider_id IS NULL

ORDER BY d.created_at;

/*
EXPECTED FINDINGS:

Four delivery records reference rider ID 9999.

Three of these records belong to the partner fleet.

BUSINESS IMPORTANCE:

Jara must be able to verify the identity of riders
associated with payment transactions.

PROPOSED CLEANING RULE:

Flag orphaned rider records for investigation
rather than silently removing them.
*/

/* =============================================================
   STEP 10: CALCULATE ORPHANED RIDER PAYMENT EXPOSURE
============================================================= */

-- PURPOSE:
-- Determine the financial value of deliveries assigned
-- to unregistered partner riders under the raw
-- payment calculation.

-- Partner riders are paid NGN 220 per kilometre.

-- DATE_TRUNC groups transactions by month.
-- SUM(distance_km) calculates total recorded distance.

SELECT

    DATE_TRUNC('month', d.created_at)
        AS delivery_month,

    COUNT(*) AS total_deliveries,

    SUM(d.distance_km)
        AS total_distance_km,

    SUM(d.distance_km) * 220
        AS payment_exposure_ngn

FROM DELIVERIES_Q4 AS d

LEFT JOIN RIDERS AS r
    ON d.rider_id = r.rider_id

WHERE r.rider_id IS NULL
  AND d.fleet = 'partner'
  AND d.status = 'delivered'

GROUP BY DATE_TRUNC('month', d.created_at)

ORDER BY delivery_month;

/*
EXPECTED FINDING:

November payment exposure: NGN 2068

BUSINESS IMPORTANCE:

Finance should verify the unregistered rider's
identity before releasing the associated payment.

The delivery should remain visible in the
financial reconciliation.
*/

/* =============================================================
   STEP 11: CHECK FLEET CLASSIFICATION CONSISTENCY
============================================================= */

-- PURPOSE:
-- Confirm that the fleet assigned to each delivery
-- matches the fleet registered in the RIDERS table.

-- A rider registered as an own-fleet rider should
-- not incorrectly receive partner-fleet payments.

-- INNER JOIN is appropriate here because this check
-- compares only riders who exist in both tables.

SELECT
    d.delivery_id,
    d.rider_id,
    d.fleet AS delivery_fleet,
    r.fleet AS registered_fleet,
    d.distance_km,
    d.created_at

FROM DELIVERIES_Q4 AS d

INNER JOIN RIDERS AS r
    ON d.rider_id = r.rider_id

WHERE d.fleet <> r.fleet;

/*
EXPECTED FINDING:

Zero mismatched fleet classifications.

BUSINESS IMPORTANCE:

Incorrect fleet classifications could cause Jara
to pay its own riders using the external partner
payment arrangement.
*/

/* =============================================================
   STEP 12: PROFILE DELIVERY STATUS VALUES
============================================================= */

-- PURPOSE:
-- Identify inconsistent delivery status values,
-- capitalization differences and alternative terms.

-- GROUP BY groups identical raw status values.

SELECT
    status,
    COUNT(*) AS total_records
FROM DELIVERIES_Q4
GROUP BY status
ORDER BY total_records DESC;

/*
EXPECTED FINDINGS:

delivered: 2844
failed:     250
cancelled:  159
completed:   31
Delivered:   12
Failed:       5

DATA QUALITY ISSUES:

1. Inconsistent capitalization.
2. Alternative delivery status terminology.
3. Exact lowercase filters may exclude valid deliveries.
*/

-- Investigate what happens when status values
-- are converted to lowercase and trimmed.

-- LOWER converts text to lowercase.
-- TRIM removes leading and trailing spaces.

SELECT
    LOWER(TRIM(status)) AS normalized_status,
    COUNT(*) AS total_records
FROM DELIVERIES_Q4
GROUP BY LOWER(TRIM(status))
ORDER BY total_records DESC;

/*
PROPOSED CLEANING RULE:

delivered  -> delivered
Delivered  -> delivered
completed  -> delivered
failed     -> failed
Failed     -> failed
cancelled  -> cancelled

The assumption that completed means delivered
must be confirmed with Operations.

The October bank reconciliation provides
supporting evidence for this mapping.
*/

/* =============================================================
   STEP 13: PROFILE CATEGORICAL DATA
============================================================= */

-- PURPOSE:
-- Examine the different categorical values in the
-- datasets to identify unexpected classifications.

-- Check the number of riders in each fleet.

SELECT
    fleet,
    COUNT(*) AS total_riders
FROM RIDERS
GROUP BY fleet
ORDER BY total_riders DESC;

/*
EXPECTED FINDINGS:

Own fleet:     20 riders
Partner fleet: 14 riders
Total:         34 riders
*/

-- Check delivery volume by fleet.

SELECT
    fleet,
    COUNT(*) AS total_deliveries
FROM DELIVERIES_Q4
GROUP BY fleet
ORDER BY total_deliveries DESC;

-- Check delivery volume by pickup city.

SELECT
    pickup_city,
    COUNT(*) AS total_deliveries
FROM DELIVERIES_Q4
GROUP BY pickup_city
ORDER BY total_deliveries DESC;

-- Check vehicle types used by riders.

SELECT
    vehicle_type,
    COUNT(*) AS total_riders
FROM RIDERS
GROUP BY vehicle_type
ORDER BY total_riders DESC;

-- Check customer tiers.

SELECT
    tier,
    COUNT(*) AS total_customers
FROM CUSTOMERS_T
GROUP BY tier
ORDER BY total_customers DESC;

/*
BUSINESS IMPORTANCE:

Categorical profiling helps identify invalid
classifications and understand the distribution
of business activities.
*/

/* =============================================================
   STEP 14: PROFILE DELIVERY DISTANCE DISTRIBUTION
============================================================= */

-- PURPOSE:
-- Understand the statistical distribution of
-- delivery distances and identify possible outliers.

-- MIN identifies the smallest recorded distance.
-- MAX identifies the largest recorded distance.
-- AVG calculates the average distance.
-- MEDIAN identifies the middle distance.
-- STDDEV measures how widely distances are dispersed.

SELECT

    COUNT(*) AS total_deliveries,

    MIN(distance_km)
        AS minimum_distance,

    MAX(distance_km)
        AS maximum_distance,

    ROUND(AVG(distance_km), 2)
        AS average_distance,

    MEDIAN(distance_km)
        AS median_distance,

    ROUND(STDDEV(distance_km), 2)
        AS standard_deviation

FROM DELIVERIES_Q4;

/*
EXPECTED FINDINGS:

Minimum distance: 1.2 km
Median distance:  7.1 km
Maximum distance: 26100 km

DATA QUALITY ISSUE:

The maximum distance is unrealistic for a
last-mile delivery operation.

A significant difference between the average
and median suggests extreme outliers.

BUSINESS IMPORTANCE:

Since partner payments are calculated using
distance, abnormal distances directly affect
the financial report.
*/

/* =============================================================
   STEP 15: IDENTIFY IMPOSSIBLE DELIVERY DISTANCES
============================================================= */

-- PURPOSE:
-- Identify delivery distances that violate the
-- expected business rules.

-- The capstone identifies 100 km as a relevant
-- upper distance threshold for investigation.

-- Zero and negative distances are also investigated.

SELECT
    delivery_id,
    rider_id,
    customer_id,
    fleet,
    pickup_city,
    distance_km,
    status,
    created_at

FROM DELIVERIES_Q4

WHERE distance_km > 100
   OR distance_km <= 0

ORDER BY distance_km DESC;

-- Count the total number of abnormal records.

SELECT
    COUNT(*) AS abnormal_distance_records
FROM DELIVERIES_Q4
WHERE distance_km > 100
   OR distance_km <= 0;

/*
EXPECTED FINDING:

107 abnormal distance records.
*/

-- Investigate abnormal distances by date and fleet.

-- PURPOSE:
-- Determine whether the abnormal records occurred
-- randomly or within a specific period.

SELECT

    CAST(created_at AS DATE)
        AS delivery_date,

    fleet,

    COUNT(*)
        AS abnormal_records,

    MIN(distance_km)
        AS minimum_distance,

    MAX(distance_km)
        AS maximum_distance,

    SUM(distance_km)
        AS total_abnormal_distance

FROM DELIVERIES_Q4

WHERE distance_km > 100
   OR distance_km <= 0

GROUP BY
    CAST(created_at AS DATE),
    fleet

ORDER BY
    delivery_date,
    fleet;

/*
EXPECTED FINDINGS:

All 107 abnormal records belong to the partner fleet.

Affected period:
November 17 to November 23, 2025.

This suggests that the issue was concentrated
within a specific fleet and time period.
*/

-- Investigate abnormal distances by rider.

SELECT
    rider_id,
    fleet,
    COUNT(*) AS abnormal_records,
    MIN(distance_km) AS minimum_distance,
    MAX(distance_km) AS maximum_distance,
    SUM(distance_km) AS total_abnormal_distance

FROM DELIVERIES_Q4

WHERE distance_km > 100

GROUP BY
    rider_id,
    fleet

ORDER BY abnormal_records DESC;

/* =============================================================
   STEP 16: INVESTIGATE DISTANCE UNIT CONVERSION
============================================================= */

-- PURPOSE:
-- Investigate whether distances were recorded
-- in metres instead of kilometres.

-- 1000 metres equals 1 kilometre.

-- Dividing abnormal distances by 1000 may
-- recover their intended kilometre values.

-- IMPORTANT:
-- This query does not modify the raw data.
-- It only investigates a potential cleaning rule.

SELECT

    delivery_id,

    rider_id,

    fleet,

    status,

    created_at,

    distance_km AS original_distance,

    distance_km / 1000.0
        AS proposed_corrected_distance,

    distance_km * 220
        AS original_payment_ngn,

    (distance_km / 1000.0) * 220
        AS proposed_payment_ngn,

    (distance_km - distance_km / 1000.0) * 220
        AS potential_overpayment_ngn

FROM DELIVERIES_Q4

WHERE distance_km > 100
  AND fleet = 'partner'

ORDER BY original_distance DESC;

/*
EXAMPLE:

Original distance: 26100
Corrected distance: 26.1 km

The corrected distance is more realistic for
a last-mile delivery.

PROPOSED CLEANING RULE:

Apply the conversion only to records matching
the confirmed affected fleet and date range.

Do not automatically divide every future distance
greater than 100 km by 1000.

The upstream cause requires confirmation.
*/

/* =============================================================
   STEP 17: VALIDATE NUMERIC VALUES AND DATE COVERAGE
============================================================= */

-- PURPOSE:
-- Identify additional numeric data defects and confirm
-- that the dataset covers the expected quarter.

-- CASE WHEN evaluates a condition and returns
-- a value when that condition is true.

-- COUNT ignores NULL results.

SELECT

    COUNT(
        CASE
            WHEN delivery_fee < 0 THEN 1
        END
    ) AS negative_delivery_fees,

    COUNT(
        CASE
            WHEN distance_km <= 0 THEN 1
        END
    ) AS nonpositive_distances,

    MIN(created_at)
        AS earliest_delivery,

    MAX(created_at)
        AS latest_delivery

FROM DELIVERIES_Q4;

/*
BUSINESS IMPORTANCE:

Negative delivery fees and nonpositive distances
could indicate errors in operational systems.

Date validation ensures that the dataset covers
the expected financial reporting period.
*/

-- Check for records outside the expected quarter.

SELECT *
FROM DELIVERIES_Q4
WHERE created_at < '2025-10-01'
   OR created_at >= '2026-01-01';

/* =============================================================
   STEP 18: REPRODUCE THE ORIGINAL FINANCE REPORT
============================================================= */

-- PURPOSE:
-- Reproduce the original incorrect partner fleet
-- cost report before applying any data cleaning.

-- This establishes a financial baseline and
-- demonstrates how Finance arrived at its figures.

-- Partner fleet rate: NGN 220 per kilometre.

-- The original report uses:
-- 1. Raw delivery distances.
-- 2. Exact lowercase delivered status.
-- 3. Partner fleet classification.
-- 4. Raw records, including duplicates.

SELECT

    DATE_TRUNC('month', created_at)
        AS delivery_month,

    COUNT(*)
        AS total_paid_deliveries,

    SUM(distance_km)
        AS total_recorded_distance,

    SUM(distance_km) * 220
        AS partner_fleet_cost_ngn

FROM DELIVERIES_Q4

WHERE fleet = 'partner'
  AND status = 'delivered'

GROUP BY DATE_TRUNC('month', created_at)

ORDER BY delivery_month;

/*
EXPECTED RAW FINANCIAL RESULTS:

October:       NGN     769318
November:      NGN  127983042
December:      NGN     771386

KEY FINDING:

The November raw payment is approximately
NGN 128 million.

The raw payment calculation is affected by
abnormal distances and other data quality defects.
*/

-- Isolate the original November payment calculation.

SELECT

    COUNT(*) AS november_paid_deliveries,

    SUM(distance_km)
        AS november_recorded_distance,

    SUM(distance_km) * 220
        AS november_original_payment

FROM DELIVERIES_Q4

WHERE fleet = 'partner'
  AND status = 'delivered'
  AND created_at >= '2025-11-01'
  AND created_at < '2025-12-01';

/*
EXPECTED NOVEMBER CALCULATION:

Recorded distance: 581741.1 km

581741.1 x 220 = NGN 127983042

This reproduces the original Finance report.
*/

/* =============================================================
   STEP 19: INVESTIGATE MONTHLY OPERATIONAL PERFORMANCE
============================================================= */

-- PURPOSE:
-- Determine whether November delivery volumes
-- increased significantly compared with other months.

-- Operations claims delivery volumes were broadly
-- similar despite an increase in customer complaints.

-- Breaking the data down by month, fleet and status
-- helps uncover operational problems hidden within
-- the overall delivery count.

-- Check monthly delivery volume.

SELECT

    DATE_TRUNC('month', created_at)
        AS delivery_month,

    COUNT(*)
        AS raw_delivery_records,

    COUNT(DISTINCT delivery_id)
        AS unique_deliveries

FROM DELIVERIES_Q4

GROUP BY DATE_TRUNC('month', created_at)

ORDER BY delivery_month;

-- Check delivery volume by month and fleet.

SELECT

    DATE_TRUNC('month', created_at)
        AS delivery_month,

    fleet,

    COUNT(DISTINCT delivery_id)
        AS total_deliveries

FROM DELIVERIES_Q4

GROUP BY
    DATE_TRUNC('month', created_at),
    fleet

ORDER BY
    delivery_month,
    fleet;

-- Check delivery status by month and fleet.

SELECT

    DATE_TRUNC('month', created_at)
        AS delivery_month,

    fleet,

    status,

    COUNT(*) AS total_records,

    SUM(distance_km)
        AS recorded_distance_km

FROM DELIVERIES_Q4

GROUP BY
    DATE_TRUNC('month', created_at),
    fleet,
    status

ORDER BY
    delivery_month,
    fleet,
    status;

/*
BUSINESS IMPORTANCE:

Overall delivery volumes may remain stable while
failed deliveries increase.

Splitting the results by fleet and delivery status
helps identify the affected operational area.

These are raw profiling results.

Final operational metrics should be calculated
from the cleaned dbt staging models.
*/

/* =====================================================
   VALIDATE CUSTOMER STAGING MODEL
===================================================== */

-- PURPOSE:
-- Confirm that all customer records have been
-- successfully transformed by dbt.

SELECT
    COUNT(*) AS total_customers,

    COUNT(DISTINCT customer_id)
        AS unique_customers,

    COUNT(*) - COUNT(customer_id)
        AS missing_customer_ids

FROM PC_DBT_DB.DBT_ANALYTICS.STG_CUSTOMERS;

/* ========================================================
   VALIDATE PARTNER FLEET FINANCIAL MART
======================================================== */

-- PURPOSE:
-- Retrieve the monthly partner fleet payments
-- calculated by the dbt financial mart.

USE DATABASE PC_DBT_DB;

USE SCHEMA DBT_ANALYTICS;

SELECT *
FROM MART_PARTNER_COST
ORDER BY delivery_month;

/* ========================================================
   NOVEMBER FINANCIAL RECONCILIATION
======================================================== */

-- PURPOSE:
-- Compare the original incorrect partner payment
-- with the corrected dbt financial calculation.

SELECT

    delivery_month,

    -- Original incorrect Finance report.

    127983042 AS original_report_ngn,

    -- Corrected payment from the financial mart.

    total_partner_cost_ngn
        AS corrected_payment_ngn,

    -- Calculate the potential overpayment.

    127983042 - total_partner_cost_ngn
        AS potential_overpayment_ngn,

    -- Calculate the percentage reduction.

    ROUND(

        (127983042 - total_partner_cost_ngn)

        / 127983042.0 * 100,

        2

    ) AS percentage_reduction,

    payment_pending_verification_ngn,

    verified_partner_cost_ngn

FROM PC_DBT_DB.DBT_ANALYTICS.MART_PARTNER_COST

WHERE delivery_month = '2025-11-01';

/* =====================================================
   PROJECT: JARA LOGISTICS CAPSTONE
   PURPOSE: CREATE SUPPORT TICKET DESTINATION TABLE
===================================================== */

USE DATABASE JARA_LOGISTICS;

USE SCHEMA RAW;

-- Create a destination table for the weekly
-- support ticket aggregation exported from MongoDB.

CREATE TABLE IF NOT EXISTS SUPPORT_WEEKLY (

    -- Monday of each reporting week.
    WEEK_START DATE,

    -- Type of customer complaint.
    CATEGORY VARCHAR(100),

    -- Number of recorded support tickets.
    TICKET_COUNT INTEGER

);

/* =====================================================
   VALIDATE MONGODB SUPPORT TICKET INGESTION

   PURPOSE:
   Confirm that all original support tickets are
   represented in the imported aggregation.
===================================================== */

SELECT

    COUNT(*) AS aggregated_records,

    SUM(ticket_count) AS total_support_tickets,

    MIN(week_start) AS earliest_week,

    MAX(week_start) AS latest_week

FROM JARA_LOGISTICS.RAW.SUPPORT_WEEKLY;

/* =====================================================
   VALIDATE AGGREGATION GRANULARITY

   PURPOSE:
   Ensure that each week and complaint category
   combination appears only once.
===================================================== */

SELECT
    week_start,
    category,
    COUNT(*) AS number_of_records

FROM JARA_LOGISTICS.RAW.SUPPORT_WEEKLY

GROUP BY week_start, category

HAVING COUNT(*) > 1;

/* =====================================================
   ACCESS SETUP (omitted from portfolio copy)
===================================================== */

/* =====================================================
   VALIDATE WEEKLY OPERATIONAL MART

   PURPOSE:
   Inspect weekly delivery performance and
   customer support metrics.
===================================================== */

SELECT *

FROM PC_DBT_DB.DBT_ANALYTICS.MART_WEEKLY_OPERATIONS

ORDER BY week_start;

/* =====================================================
   VALIDATE OPERATIONAL INTEGRATION COMPLETENESS

   PURPOSE:
   Ensure that joining weekly aggregated data
   has not duplicated or lost records.
===================================================== */

SELECT

    COUNT(*) AS reporting_weeks,

    SUM(total_deliveries) AS quarterly_deliveries,

    SUM(total_support_tickets) AS quarterly_tickets

FROM PC_DBT_DB.DBT_ANALYTICS.MART_WEEKLY_OPERATIONS;

/* =====================================================
   ANALYSE NOVEMBER OPERATIONAL PERFORMANCE

   PURPOSE:
   Identify weekly delivery failures and compare
   them with customer complaint volumes.
===================================================== */

SELECT

    week_start,

    total_deliveries,

    partner_deliveries,

    partner_failed_deliveries,

    partner_failure_rate_pct,

    own_failure_rate_pct,

    total_support_tickets,

    late_delivery_tickets,

    failed_delivery_tickets,

    tickets_per_100_deliveries

FROM PC_DBT_DB.DBT_ANALYTICS.MART_WEEKLY_OPERATIONS

WHERE week_start >= '2025-10-27'
  AND week_start < '2025-12-01'

ORDER BY week_start;

/* =====================================================
   ANALYSE MONTHLY PERFORMANCE BY FLEET

   PURPOSE:
   Determine whether the increase in November
   complaints coincided with increased delivery
   volumes or declining operational performance.
===================================================== */

SELECT

    DATE_TRUNC('month', created_at)
        AS delivery_month,

    fleet,

    COUNT(*) AS total_deliveries,

    COUNT_IF(status = 'delivered')
        AS successful_deliveries,

    COUNT_IF(status = 'failed')
        AS failed_deliveries,

    COUNT_IF(status = 'cancelled')
        AS cancelled_deliveries,

    ROUND(

        COALESCE(COUNT_IF(status = 'failed'), 0) * 100.0

        / NULLIF(COUNT(*), 0),

        2

    ) AS failure_rate_pct

FROM PC_DBT_DB.DBT_ANALYTICS.STG_DELIVERIES

GROUP BY 1, 2

ORDER BY 1, 2;

SELECT *
FROM PC_DBT_DB.DBT_ANALYTICS.MART_WEEKLY_OPERATIONS
ORDER BY WEEK_START;
