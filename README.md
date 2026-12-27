# Finance Order-to-Cash Analytics (dbt + BigQuery)

An analytics engineering project that models the order-to-cash process of a fictional online apparel retailer. The goal is to give Finance one trusted view of **revenue (accrual)** and **collections (cash)**, each compared with its plan.

> **Status: in progress.** The staging layer is built and tested. The intermediate layer, marts and dashboard are planned; see [Project status](#project-status).

## Business questions

1. **Revenue, plan vs actual:** Where is this month's net revenue against budget, and which product category drives the variance?
2. **Cash, plan vs actual:** How much cash was expected this month, and how much was actually collected?
3. **Collections risk:** Which customer segments and countries pay late the most?

The stakeholders, revenue recognition rules and 10 KPI definitions were written before the modeling started. They are in [PROJECT_BRIEF.md](PROJECT_BRIEF.md).

## Project status

| Area | Scope | Status |
|---|---|---|
| Project brief | Business rules, KPI definitions, planned layers | Done |
| Staging | 4 models with 13 data tests | Done |
| Synthetic finance data | Payment terms, payments, monthly revenue budget | Planned |
| Intermediate | Invoice lines, credit memos, due dates, payment allocation | Planned |
| Marts | Star schema and reporting marts | Planned |
| CI | Automated dbt checks on pull requests | Planned |
| Dashboard | Revenue, cash and receivables reporting | Planned |

## Architecture

Solid boxes exist in this repository. Dashed boxes are planned.

```mermaid
flowchart LR
    A[(theLook public dataset)] --> B[Staging]
    B --> C[Intermediate]
    S[(Synthetic finance data)] --> C
    C --> D[Marts]
    D --> E[Dashboard]
    classDef planned stroke-dasharray: 5 5
    class S,C,D,E planned
```

## Staging models

Each model reads one source table. It renames columns, casts types and standardizes values, with no business logic. All models are materialized as views.

| Model | Grain | What it does |
|---|---|---|
| `stg_thelook__orders` | One row per order | Clear key and timestamp names, lowercase status |
| `stg_thelook__order_items` | One row per order item | Lowercase item status, sale price cast to `NUMERIC` |
| `stg_thelook__products` | One row per product | Cost and retail price cast to `NUMERIC` |
| `stg_thelook__users` | One row per customer | Keeps country, traffic source and registration date; leaves out personal data |

**Tests:** 4 `unique`, 8 `not_null`, and 1 `relationships` test that checks every order item belongs to an existing order.

`models/orders_summary.sql` is a small query used to check the source connection. It is not part of the staging layer.

## Key modeling decisions

- **Revenue is recognized at shipment.** The invoice date is `shipped_at`, not the order date.
- **Returns are credit memos.** The original invoice stays, and the return is recorded separately at `returned_at`.
- **Processing items are order backlog**, not revenue. Cancelled items are excluded.

These rules are defined in the brief and will be implemented in the intermediate layer.

## Data

- **Source:** `bigquery-public-data.thelook_ecommerce`, a synthetic e-commerce dataset published by Google. Tables used: `orders`, `order_items`, `products`, `users`.
- **Planned:** payment terms, payments and budget data, generated with a seeded Python script.

No company-internal data, schemas or business rules are used.

## Run it locally

You need Python, a Google Cloud project with BigQuery enabled, and the [gcloud CLI](https://cloud.google.com/sdk/docs/install).

```bash
git clone https://github.com/hilalbastellioglu/finance-o2c-dbt.git
cd finance-o2c-dbt
python -m venv .venv
source .venv/bin/activate      # Windows: .venv\Scripts\activate
pip install -r requirements.txt
gcloud auth application-default login
```

Add this profile to `~/.dbt/profiles.yml`:

```yaml
finance_o2c:
  target: dev
  outputs:
    dev:
      type: bigquery
      method: oauth
      project: your-gcp-project-id
      dataset: dbt_dev
      location: US   # the public dataset is in the US region
      threads: 4
```

Then build the models and run the tests:

```bash
cd finance_o2c
dbt debug
dbt build
```

## Repository structure

```text
├── PROJECT_BRIEF.md          # Business context, rules and KPI definitions
├── requirements.txt          # Pinned dbt versions
└── finance_o2c/              # dbt project
    ├── dbt_project.yml
    └── models/
        ├── orders_summary.sql
        └── staging/thelook/  # Sources, staging models and tests
```

## Author

**Hilal Baş Tellioğlu** · [LinkedIn](https://www.linkedin.com/in/hilal-ba%C5%9F-b2b6961aa/)
