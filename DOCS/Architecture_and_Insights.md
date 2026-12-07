# Architecture and business insights

## My data engineering approach
I separated raw ingestion, transformation and reporting so that I could trace the metrics back to their source.
```
flowchart TD
    A[Snowflake raw deliveries] --> D[stg_deliveries]
    B[Raw riders] --> R[stg_riders] --> D
    C[Raw customers] --> S[stg_customers] --> D
    E[MongoDB weekly support export] --> T[stg_support_weekly]
    D --> M[mart_weekly_operations]
    T --> M
    D --> F[mart_partner_cost]
    M --> P[Power BI]
    F --> P
```

My weekly operations mart contains 14 weekly records and the financial mart uses monthly grain. I configured Power BI with a common date dimension and a disconnected measures table. Weekly and monthly grains must remain distinct; month filters on week-start dates can assign cross-month weeks differently from transaction-date reporting.

## Data quality controls
I created nine custom tests covering fleet consistency, October reconciliation, operational totals, orphaned riders, raw distance anomaly, support ticket totals, weekly uniqueness, valid distances and valid ticket counts. I ran successful dbt build and documentation generation commands. I have retained screenshots of the runs as evidence; I do not report an exact total test count here.

## Financial reconciliation
My profiling SQL documents a raw November cost of NGN 127,983,042 based on 581,741.1 recorded km at NGN 220/km. My corrected mart reports approximately NGN 702,174. I calculated the potential overstatement as NGN 127,280,868 (99.45%). I would limit the proposed conversion to confirmed affected records; do not assume every distance above 100 km is in metres. I recommend recording source-unit metadata and requiring exception approval before payment.

## What I found
- 467 tickets across 3,292 deliveries; 14.19 tickets per 100 deliveries.
- Late deliveries (137) and failed deliveries (106) account for 243 tickets, or 52.0%.
- November recorded 201 support tickets; investigate the mid-month spike and partner failure rate.
- NGN 5,544 remained pending payment verification; reconcile affected records before authorizing payment.

## My recommendations
1. Validate distance units at ingestion and quarantine anomalies.
2. Monitor delivery and complaint rates by fleet and week; investigate spikes by route and operational context.
3. Enforce uniqueness and reconciliation tests before publishing marts.
4. Use a controlled payment approval workflow for unverified costs.
5. Monitor data freshness and build failures; automation is a future enhancement, not an implemented claim.

## Publication checklist
Before publishing, I will review SQL and dbt configuration for secrets, usernames, account identifiers and sensitive data. Review the PBIX for embedded data. Crop browser URLs and account details from screenshots. Keep original exports private and publish only approved material.
