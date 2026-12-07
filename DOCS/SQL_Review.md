# Snowflake SQL: portfolio preparation

I used Snowflake SQL to profile the source data, investigate anomalies, reconcile partner costs and validate the analytical outputs. My portfolio SQL is a cleaned copy of the original 1,582-line working script.

## Changes in the portfolio copy
- Removed a duplicated STEP 16 investigation and a stray standalone INFORMATION_SCHEMA reference.
- Removed ACCOUNTADMIN switches, GRANT statements and a personal DESCRIBE USER query.
- Used DBT_ANALYTICS as a placeholder target schema and removed the rider name from an explicit projection.
- Retained profiling, reconciliation, support ingestion checks and mart validation.
- Added the final statement terminator and identified setup DDL separately from read-only checks.

## Execution notes
I have retained the original script separately. The portfolio copy has been reviewed statically but has not been rerun against Snowflake. To reproduce the analysis, configure the correct target schema and role, confirm that the source tables exist and execute the relevant sections individually.

I will review all remaining project files for credentials and sensitive information before publication. SELECT * previews may expose source records.
