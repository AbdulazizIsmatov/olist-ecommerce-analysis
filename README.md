# Olist E-commerce Performance Analysis | PostgreSQL + Power BI

An end-to-end analysis of **~100K orders from Olist**, Brazil's largest department-store marketplace (Jan 2017 – Aug 2018). The data is modelled in **PostgreSQL**, explored with **SQL**, and presented in a **5-page interactive Power BI report**. The report covers sales, customer retention, delivery performance, products & sellers, and customer satisfaction & payments.

![Executive Summary](images/01_executive_summary.png)

📄 **Quick look without Power BI:** [full report as PDF](report/Olist_E-commerce_Report.pdf)

---

## Business questions

1. How are revenue, orders and order value developing, and what drives them?
2. Do customers come back, and how much is a returning customer worth?
3. How reliable is delivery, where does the time go, and where are orders late?
4. Which categories and sellers generate the revenue, and how concentrated is it?
5. What makes customers unhappy, and how do they pay?

## Headline findings

| Area | Finding |
|---|---|
| **Growth** | R$ 13.45M item revenue from 97.9K orders (AOV R$ 137). Jan–Aug 2018 revenue was **+138% vs Jan–Aug 2017**. The peak was **Nov 2017 (Black Friday): R$ 1.0M**. |
| **Retention** | **97% of customers bought only once.** Just **2.15%** came back on a later day (3.00% placed 2+ orders, but 0.84 points of that are same-day repeat orders, i.e. basket splitting, not loyalty). Returners spend **2× more** (R$ 271 vs R$ 139) but bring only 4.1% of revenue. |
| **Delivery** | Orders arrive in **12.5 days** but are promised in **23.6**. On-time rate is 91.9%, yet late rates spike to **14% (Nov 2017)** and **21% (Mar 2018)**. Promised dates are padded, so on-time % partly reflects how generous the promise is. |
| **Satisfaction** | Lateness is a major, measurable driver of bad reviews. On-time orders average **4.29★**, late orders **2.57★**, and orders 8+ days late **~1.7★**. **38% of 1-star reviews** come from late orders, vs 3% of 5-star reviews. But **62% of 1-star orders arrived on time**, so product and seller quality matter too. |
| **Sellers** | The **top 10% of 3,029 sellers earn 67% of revenue**. São Paulo sellers generate 64%. Same-state orders arrive in 7.9 days vs 15.0 across states. |
| **Payments** | Credit cards carry 78% of payment value, and 67% of card payments are split into installments. 10-installment orders average **R$ 412 vs R$ 120** at 1×. |

---

## Key definitions

- **Revenue:** item price, excluding freight, for orders that were not canceled or unavailable.
- **Customers with 2+ orders (3.00%, page 1):** customers with two or more delivered orders, including same-day repeats.
- **Returning rate (2.15%, page 2):** customers who ordered again on a *later calendar day* than their first delivered order. Same-day repeats are excluded because 96% of them happen within an hour.
- **On time / late:** delivered date ≤ / > estimated date, for delivered orders only.
- **Promised days:** estimated delivery date minus purchase date.

---

## Report pages

### 1. Executive Summary
Revenue, orders, AOV, customers with 2+ orders and on-time delivery. The arrows compare the latest month with the month before (Aug vs Jul 2018). Also shows the monthly revenue trend and revenue by category and by state.

### 2. Customers & Retention
![Customers & Retention](images/02_customers_retention.png)

- KPIs: returning customer rate, unique customers, returners' revenue share, average days to a 2nd order
- Monthly buyers vs the share of returning buyers (a cohort-style view)
- Distribution of customers by number of orders (1 / 2 / 3+)
- Customers and returning rate by state

### 3. Delivery & Logistics
![Delivery & Logistics](images/03_delivery_logistics.png)

- KPIs: average delivery days vs promise, late-order %, average days late (for late orders), carrier share of lead time, freight cost
- Actual vs promised delivery time and late rate by month
- Where the days go: payment approval → seller handling → carrier transit
- Delivery days and late rate by customer state (states with 300+ orders, to avoid noisy small samples)

### 4. Products & Sellers
![Products & Sellers](images/04_products_sellers.png)

- KPIs: active sellers, revenue per seller (with median), top-10% seller revenue share, average item price
- Scatter of the top 15 categories: revenue vs average rating (bubble = orders). The line marks the overall average rating (4.09), and the Y-axis starts at 3.5, so differences look larger than they are. Only office furniture is clearly below average.
- Revenue share by seller state (top 8)
- Category scorecard (top 10): revenue, orders, price, freight %, rating, late %

### 5. Reviews & Payments
![Reviews & Payments](images/05_reviews_payments.png)

- KPIs: average review, 5-star share, 1–2 star share, credit-card share, average installments
- Monthly late rate vs average rating
- Share of orders delivered late, by star rating
- Payment mix and order value by number of installments

---

## Recommendations

1. **Protect the rating during peaks.** Late rates triple in Black Friday and Feb–Mar, and ratings fall with them. Book extra carrier capacity before November. Notify customers as soon as an order is at risk, since orders only 1–3 days late still lose ~0.5★.
2. **Make delivery promises smarter, not just shorter.** Promises are ~11 days longer than actual delivery. Shorter, region-specific estimates **may** lift conversion (a hypothesis: this dataset has no traffic data to test it), but Aug 2018 shows the risk: when promises were cut to 15 days, the late rate rose to 10%. Tighten estimates where carriers already deliver fast (SP, MG, PR) first.
3. **Bring stock closer to the North-East.** Same-state orders arrive twice as fast. Recruiting sellers or a fulfilment hub in BA/CE/PE would cut the 15–24% late rates in AL, MA, CE and SE.
4. **Launch a 90-day win-back programme.** 55% of later-day returners come back within 90 days. A post-delivery voucher or email sequence in that window targets the 97% of one-time buyers. Each converted customer roughly doubles in value.
5. **Manage sellers as two groups.** Run key-account management for the ~300 sellers who make 67% of revenue. Give onboarding and logistics support to the long tail, where the median seller earned R$ 835 in 20 months.
6. **Fix bulky-category experience.** Office furniture has the lowest rating among the top categories (3.63★), and furniture freight is ~24–25% of the item price. Review packaging, carriers and freight pricing for heavy items.
7. **Use installments as a sales lever.** Promote interest-free installments on high-ticket categories, where basket size rises steeply with installments.

## Limitations

- **Correlation, not causation.** Late orders also tend to be far-away or bulky ones, so the link between lateness and low ratings is not proven to be causal.
- **Padded promises.** Estimated delivery dates are generous, so the on-time rate looks high. Judge delivery by actual days and by peak months, not by on-time % alone.
- **Recent months may be understated.** Orders from Jul–Aug 2018 are counted only if delivered before the data was cut, so their delivery times and late rates are probably too low.
- **Two years of data.** Seasonality is based on a single Black Friday (2017).

---

## Data

- **Source:** [Brazilian E-Commerce Public Dataset by Olist (Kaggle)](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce). It has 9 CSV files: orders, items, payments, reviews, customers, sellers, products, category translation and geolocation. Customer data is anonymized.
- **Scope:** purchases from **1 Jan 2017 to 31 Aug 2018**. 2016 and Sep–Oct 2018 contain only a handful of orders and are excluded with a page-level filter.
- **Currency:** Brazilian Real (R$).
- **The CSV files are not stored in this repo** (size, and the original source is the right place for them). Download them from Kaggle into a `data/` folder (see below).

## Data model

Star-like model in Power BI, loaded from PostgreSQL:

```
                 DateTable (calendar)
                        │ 1:*  (Order Date)
customers ──1:1── orders ──1:*── order_items ──*:1── products ──*:1── product_category_translation
  (both-way)        │                  └──*:1── sellers
                    ├──1:*── order_payments
                    └──1:*── order_reviews
```

- `customer_unique_id` identifies the real person. `customer_id` changes with every order, so retention is always measured on `customer_unique_id`.
- Measures live in a dedicated `_Measures` table, organised into display folders by page. Measures that must respond to product, seller or review filters use `CROSSFILTER(..., BOTH)` inside the measure, instead of making relationships bidirectional.
- Helper tables: `DateTable` (DAX `CALENDAR`) and `Order Buckets` (1 / 2 / 3+ orders) for the order-count distribution.

## SQL

| File | What it does |
|---|---|
| [`sql/01_create_tables.sql`](sql/01_create_tables.sql) | Schema with primary keys, foreign keys and indexes |
| [`sql/02_load_data.sql`](sql/02_load_data.sql) | Loads the 9 CSVs with `\copy` and checks row counts |
| [`sql/03_data_quality_checks.sql`](sql/03_data_quality_checks.sql) | Date coverage, status mix, missing timestamps, duplicate reviews, untranslated categories, orders without items |
| [`sql/04_business_questions.sql`](sql/04_business_questions.sql) | 20 business questions: sales, retention, cohorts, delivery stages, late rates, seller concentration, category scorecard, review impact, payments |

Techniques used: CTEs, window functions (`LAG`, `ROW_NUMBER`, `NTILE`, running totals), `FILTER` aggregates, `PERCENTILE_CONT`, and views for reusable logic.

## DAX

- [`dax/measures.dax`](dax/measures.dax): every measure in the report, grouped by page.
- [`dax/add_measures.tmdl`](dax/add_measures.tmdl): the TMDL script that created the measures for pages 2–5.

Examples: first-purchase detection for new vs returning buyers, days to second order, top-10% seller share with `TOPN`, delivery-stage timings, and review score by lateness bucket.

## How to reproduce (optional)

You do not need to do this to see the results: the screenshots above and the [PDF report](report/Olist_E-commerce_Report.pdf) show every page. Reproducing is for anyone who wants to check the work.

1. Download the Kaggle CSVs into `data/`.
2. Create a PostgreSQL database called `olist_analysis`, then run:
   ```bash
   psql -d olist_analysis -f sql/01_create_tables.sql
   psql -d olist_analysis -f sql/02_load_data.sql
   psql -d olist_analysis -f sql/04_business_questions.sql
   ```
3. Download `Olist.business.performance.analysis.pbix` from the repo's **Releases** page and open it in Power BI Desktop (Windows). To refresh, point the PostgreSQL source at your server (`localhost` / `olist_analysis`).

## Repository structure

```
├── report/Olist_E-commerce_Report.pdf              # All 5 report pages, viewable in the browser
├── sql/                                            # PostgreSQL scripts
├── dax/                                            # All DAX measures + TMDL script
├── images/                                         # Report screenshots
└── README.md
```

The Power BI file (`.pbix`, ~54 MB) is attached under **Releases** because of its size.

AI assistants (Claude, Gemini) were used for guidance, debugging and drafting. I reviewed, ran and verified all queries, measures and findings myself.

## Tools

PostgreSQL 16 · SQL · Power BI Desktop · Power Query · DAX · TMDL

---

**Author:** Abdulaziz Ismatov · [LinkedIn](https://www.linkedin.com/in/abdulaziz-ismatov-1bb894409)
