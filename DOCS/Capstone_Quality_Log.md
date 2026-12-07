# Jara Logistics | Data quality log
I profiled the Q4 2025 source data before building the analytical marts. This log records the anomalies I identified, how I detected them and the controls I proposed. I distinguish proposed controls from verified transformations.

| Defect | Affected raw records | Detection | Resolution / control |
|---|---:|---|---|
| Exact duplicate deliveries | 9 | Compare row count with distinct IDs and distinct rows | Deduplicate exact rows; enforce delivery uniqueness |
| Missing customer IDs | 6 | Null count | Retain deliveries; flag missing customer relationship |
| Orphaned rider ID 9999 | 4 | Left join to riders | Flag missing rider; hold unverified payment amounts |
| Abnormal distances | 107 | Distance >100 km or <=0; profile by fleet and date | Investigate metres-to-km conversion for affected partner records, Nov 17-23; validate range |
| Delivered capitalization | 12 | Group raw status | Lowercase and trim |
| Failed capitalization | 5 | Group raw status | Lowercase and trim |
| Alternative status completed | 31 | Group raw status | Map to delivered subject to business confirmation and bank reconciliation |
| Support aggregation grain | Control | Group by week and category, test duplicates | Enforce unique weekly/category pairs and reconcile 467 tickets |

I used rider_id for the orphaned reference check, in line with the source schema and SQL. Defect counts may overlap and must not be added to estimate unique affected rows. Raw delivery count 3,301; distinct delivery count 3,292. My profiling script records zero non-null orphaned customer IDs. I would cross-check each resolution against the staging SQL before treating it as a verified control.
