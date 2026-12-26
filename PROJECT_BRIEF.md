# Project Brief — Order-to-Cash Finance Analytics (dbt + BigQuery)

## 1. Context
A fictional online apparel retailer sells to customers in many countries. Finance
needs one trusted view of **accrual (revenue)** and **cash (collections)**, each
compared with its plan. Today the answers come from ad-hoc queries that disagree
with each other.

## 2. Stakeholders
- **CFO / FP&A:** plan vs actual for revenue and cash
- **Credit & Collections team:** overdue receivables, slow-paying segments

## 3. Business questions
1. **Accrual – plan vs actual:** Where is this month's net revenue against budget,
   and which product category drives the variance?
2. **Cash – plan vs actual:** How much cash did we expect to collect this month
   (invoices falling due) versus what we actually collected?
3. **Collections risk:** Which customer segments and countries pay late the most?

## 4. Business rules
**Revenue recognition: invoice at shipment**

| Item status | Invoiced? | Treatment |
|---|---|---|
| Processing | No | Counted as **order backlog** |
| Shipped | Yes | Invoice date = `shipped_at` |
| Complete | Yes | Invoice date = `shipped_at` |
| Returned | Yes | Invoiced at `shipped_at`, reversed by a **credit memo** at `returned_at` |
| Cancelled | No | Excluded |

- Due date = invoice date + customer payment terms (Net 30 / 45 / 60).
- All dates are reported in **UTC**.

## 5. KPI definitions
| KPI | Definition | Grain |
|---|---|---|
| Gross Revenue | Sum of `sale_price` of invoiced items | invoice line |
| Returns | Sum of credit memo amounts | credit memo |
| Net Revenue | Gross Revenue − Returns | month × category |
| Gross Margin % | (Net Revenue − cost of non-returned items) / Net Revenue | month × category |
| Order Backlog | Sum of `sale_price` of Processing items | snapshot |
| Budget Variance | Net Revenue − Budget (amount and %) | month × category |
| Expected Cash | Open invoice amounts falling due in the month | month |
| Collected Cash | Sum of payments received in the month | month |
| Open AR & Aging | Unpaid amount by days past due: 0–30, 31–60, 61–90, 90+ | snapshot |
| DSO | Open AR / Net Revenue of the last 90 days × 90 | month |

## 6. Data sources
**Public (BigQuery):** `bigquery-public-data.thelook_ecommerce`
- `orders`, `order_items`, `products`, `users`
- The data refreshes continuously, which gives a real incremental-load scenario.

**Synthetic (Python, seeded and reproducible):**
- `customer_payment_terms`: payment terms per customer segment
- `payments`: partial and late payments against invoices
- `revenue_budget`: monthly budget per product category

No company-internal data, schemas or business rules are used.

## 7. Planned model layers
- **staging:** one model per source, renaming and type casting only
- **intermediate:** invoice lines, credit memos, due dates, payment allocation
- **marts (star schema):**
  - Dimensions: `dim_customer`, `dim_product`, `dim_date`
  - Facts: `fct_invoice_lines`, `fct_payments`, `fct_revenue_budget`
  - Reporting: `mart_revenue_vs_budget_monthly`, `mart_cash_expected_vs_collected_monthly`, `mart_ar_aging`

## 8. Out of scope (v1)
- Cash outflows: accounts payable, expenses, supplier payments (candidate for v2)
- Tax, FX conversion, general ledger postings
- Web events and logistics tables
