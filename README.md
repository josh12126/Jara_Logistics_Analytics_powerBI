# Jara Logistics Analytics
End-to-end cloud data engineering and business intelligence | Q4 2025

## Business problem
In this case, Jara Logistics had 34 riders (20 internal and 14 partner), five Nigerian cities, and 14 partner riders unpaid for 11 weeks. A threatened withdrawal puts roughly 40% of capacity at risk.
My objective was to investigate the sharp increase in partner fleet costs and customer complaints, reconcile delivery costs and provide management with reliable operational reporting.

The business problems I set out to address were:
- A disputed November partner cost of NGN 127,983,042 compared with the original October figure of NGN 769,318, despite similar delivery volumes.
- Delayed payments to 14 partner riders for 11 weeks.
- Risk of losing approximately 40% of delivery capacity if the partner withdrew its riders.
- Increasing customer complaints, particularly failed and late deliveries.
- Unreliable reporting caused by inconsistent and inaccurate source data.

## Architecture
I used Snowflake to store the raw delivery data and weekly support aggregates exported from MongoDB. I transformed the data with dbt and built two analytical marts, which I connected to Power BI. I used a common date dimension and DAX measures to support interactive reporting.

## Technology
Snowflake SQL, MongoDB (support aggregation source), dbt, Git, Power BI, DAX.

## Implementation
- I profiled raw deliveries, customers and riders for duplicate IDs, nulls, orphaned references, inconsistent statuses and abnormal distances.
- I investigated a potential metres-to-kilometres conversion issue in November partner deliveries. I identified 107 abnormal records in my profiling; the upstream cause still requires confirmation.
- I built four staging views and two physical marts: weekly operations and monthly partner cost.
- I implemented nine custom SQL tests alongside YAML model definitions.
- I built four Power BI report pages: Executive Overview, Delivery Operations, Customer Support Analytics and Partner Cost Analysis.

## Key results
| Metric | Q4 2025 |
|---|---:|
| Deliveries | 3,292 |
| Successful deliveries | 2,881 |
| Success rate | 87.52% |
| Failed deliveries | 253 |
| Cancelled deliveries | 158 |
| Support tickets | 467 |
| Tickets per 100 deliveries | 14.19 |
| Partner cost | NGN 2,251,172 |
| Verified partner cost | NGN 2,245,628 |
| Pending verification | NGN 5,544 |
| Payment verification rate | 99.75% |

My initial November finance calculation was NGN 127,983,042 (documented baseline); my corrected monthly mart reports approximately NGN 702,174. The difference of approximately NGN 127.28 million represents potential overstatement, not confirmed savings or recovered payments.

November support tickets rose to 201, with a pronounced weekly spike around mid-November. I recommend investigating its relationship to fleet failures, since the timing alone does not establish causation.

## Bank reconciliation
| Month | Corrected mart (NGN) | Bank amount (NGN) |
|---|---:|---:|
| October | 773,146 | 773,146 |
| November | 702,174 | Unpaid |
| December | 775,852 | 775,852 |

November verified amount is approximately NGN 700,106; NGN 2,068 remains pending rider verification. I would confirm the exact amounts directly against the mart before authorizing payment.

## Project layout
- DBT/: exported dbt models, tests and project configuration.
- SQL/: reviewed Snowflake profiling and reconciliation script.
- PowerBI/: report file (share only if embedded data is approved).
- Screenshots/: sanitized technical and dashboard evidence.
- Docs/: architecture and business findings.
- Data/: only approved, anonymized or synthetic inputs.

## Reproduction
Load authorized source datasets into Snowflake, configure a least-privilege dbt role and target schema, review source mappings, then run `dbt build` and `dbt docs generate`. Configure Power BI to use the resulting marts and refresh. The SQL portfolio copy uses DBT_ANALYTICS as a placeholder target schema. Run individual sections after reviewing prerequisites; it is not a one-click deployment script.


## Future Enhancements
To further improve the solution, I plan to:
- Automate data ingestion and dbt pipeline execution.
- Implement CI/CD workflows using GitHub Actions.
- Introduce automated data quality alerts.
- Configure scheduled Power BI report refreshes.
- Enhance delivery performance monitoring.
- Implement incremental data processing to support scalability.


## Power BI Dashboards

### Executive Overview
![Executive Overview](Screenshots/02_Executive_Overview.PNG)

### Delivery Operations
![Delivery Operations](Screenshots/03_Delivery_Operations.PNG)

### Customer Support Analytics
![Customer Support Analytics](Screenshots/04_Customer_Support_Analytics.PNG)

### Partner Cost Analytics
![Partner Cost Analytics](Screenshots/05_Partner_Cost_Analytics.PNG)

## Power BI Data Model
![Data Model](Screenshots/01_Data_Model.PNG)

## dbt Data Lineage
![Data Lineage](Screenshots/08_DBT_Data_Lineage.PNG)

## dbt Data Quality Testing
![Successful Build](Screenshots/07_Successful_Build.PNG)

