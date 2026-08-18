# NYC Taxi Analytics Platform

Portfolio data platform built on **Google Cloud Platform (BigQuery)**, **dbt Cloud**, and **Looker**, using NYC Taxi & Limousine Commission (TLC) public data as the source.

## Architecture

```
bigquery-public-data.new_york_taxi_trips  (public source)
            │
            ▼
   ┌─────────────────┐
   │     staging      │  views: cleaning, renaming, type standardization
   └─────────────────┘
            │
            ▼
   ┌─────────────────┐
   │   intermediate   │  view: Yellow + Green union, quality filters, surrogate keys
   └─────────────────┘
            │
            ▼
   ┌─────────────────┐
   │       marts       │  dimensional model (Star Schema)
   │  fct_trips (view)  │
   │  dim_date           │
   │  dim_zone           │
   │  dim_payment_type   │
   └─────────────────┘
            │
            ▼
        Looker (LookML + Dashboards)
```

## Dimensional model

- **Fact**: `fct_trips` — one row per trip (Yellow + Green Taxi, Jan-Mar 2022)
- **Dimensions**: `dim_date`, `dim_zone`, `dim_payment_type`

## Scope note: BigQuery Sandbox

This project runs entirely on GCP's **free tier without a billing account attached** (BigQuery Sandbox), by design, to keep the portfolio zero-cost. That constraint directly shaped several implementation decisions documented below — in a production environment with billing enabled, the fact table would instead be a partitioned, incremental table (see "Data quality & engineering findings").

## Data quality & engineering findings

Building this project surfaced a series of real data engineering problems, each diagnosed and resolved:

1. **Duplicate zone records in the public source** — `taxi_zone_geom` has multiple rows per `zone_id` when a zone spans more than one geographic polygon (e.g. islands like Governor's Island/Ellis Island/Liberty Island). Fixed with `distinct` in staging, enforced by a `unique` test.
2. **dbt Fusion engine test syntax migration** — dbt Cloud's new Fusion engine (2.0.0-preview) requires generic test arguments (`values`, `field`, `to`) to be nested under an `arguments:` key.
3. **Classic incremental model pitfall** — a failed build left an empty target table; on the next run, `is_incremental()` evaluated to true and `MAX(date) FROM <empty table>` returned `NULL`, silently filtering out 100% of rows. Fixed with a forced `--full-refresh`.
4. **BigQuery Sandbox storage quota** — projects without a linked billing account are capped at ~10GB of storage. Solved by scoping the dataset down to a 3-month window (Jan-Mar 2022) instead of the full year.
5. **Sandbox partition expiration tied to column value, not load date** — BigQuery Sandbox enforces a hard 60-day partition expiration that is calculated from the *value* of the partitioning column, not the table's creation date. Since the dataset is historical (2022), any table partitioned by `pickup_date` was purged immediately upon creation. This limit cannot be overridden without billing enabled. Resolved by materializing `fct_trips` as a **view** (no physical storage, no partition expiration) instead of a partitioned table, with a `cluster_by`-only physical table as the documented production alternative.
6. **Corrupted table object in Sandbox mode** — after repeated failed attempts to set an unsupported partition expiration, the `fct_trips` table object itself became unrecoverable — even `DROP TABLE` failed against that specific identifier. Worked around with a dbt `alias` (`fct_taxi_trips`) to create a fresh object under a different physical name.
7. **Charge/reversal pairs disguised as duplicates** — a failed uniqueness test on the surrogate key led to discovering ~39,000 trips (0.4%) with a mirrored record carrying identical trip details but negated financial amounts — voided/reversed charges, not real duplicate trips. Filtered out with `total_amount >= 0`.
8. **Insufficient surrogate key** — the initial surrogate key (`service_type`, `vendor_id`, `pickup_datetime`, `dropoff_datetime`, `pickup_location_id`) still collided on ~9 million rows for a handful of trips that coincidentally shared the same start second and pickup zone but had different destinations. Resolved by iteratively testing `COUNT(DISTINCT ...)` combinations and adding `dropoff_location_id` and `trip_distance` to the key.

## Technical decisions

- **Clustering** on `pickup_date`, `service_type`, and `pickup_location_id` to reduce bytes scanned on filtered queries — direct cost control in BigQuery. (In production with billing enabled, this would be paired with **monthly partitioning** on `pickup_date`.)
- **Data quality tests** (`not_null`, `unique`, `accepted_values`, `relationships`) across every layer, with referential integrity enforced between the fact and dimension tables.
- **Configurable date window** via dbt variables (`taxi_data_year`, `taxi_start_month`, `taxi_end_month`) to make the scope easy to expand once billing is enabled.

## Stack

| Layer | Tool |
|---|---|
| Data Warehouse | Google BigQuery |
| Transformation | dbt Cloud |
| Orchestration | dbt Cloud (Jobs) |
| BI / Semantic Layer | Looker (LookML) |
| Data source | `bigquery-public-data.new_york_taxi_trips` |

## How to run

```bash
dbt deps
dbt build
```

## Next steps

- [ ] LookML: explores and dashboards on top of `fct_trips`
- [ ] Materialized views / BI Engine for the most-queried fields in Looker
- [ ] Terraform for dataset provisioning and IAM permissions
- [ ] CI (GitHub Actions) running `dbt build` on pull requests
