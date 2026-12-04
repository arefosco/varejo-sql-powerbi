# Olist Retail: SQL, star schema and Power BI

[🇧🇷 Português](README.md) · 🇺🇸 English

A retail analytics case on public data from **~100k orders** of a Brazilian marketplace (Olist, 2016–2018): **PostgreSQL in Docker**, a **star schema**, **10 analytical queries** (CTEs, JOINs, window functions, cohorts) and a **Power BI dashboard** build guide with DAX measures.

## Business questions

1. **Which categories and regions drive revenue**, and how does it evolve month by month?
2. **How do delivery delays affect the customer's review score?**
3. **Where does shipping weigh too much** on the order value?
4. **Do customers come back?** How much revenue comes from repeat purchases?
5. **Which sellers concentrate delays** and bad reviews?

> The dataset has no product cost, so **margin cannot be computed**. The analysis covers revenue, shipping, delivery, satisfaction and retention.

## What the data shows

Period: **Jan 2017 to Aug 2018** (complete months). Revenue = products + shipping of non-canceled orders. Every number below comes from the queries in [`sql/analises/`](sql/analises/), with results saved in [`docs/resultados/`](docs/resultados/).

**Revenue and concentration**
- **R$15.68 million** across **97,910 orders**, with an average ticket of **R$160.18**.
- Jan–Aug **2018 revenue grew 140.4%** over 2017 (R$8.59M vs. R$3.57M), but it has **plateaued** at R$1.0–1.16M per month since Jan 2018. The peak was **Nov 2017** (Black Friday): R$1.17M, +53.3% over October.
- **7 of 74 categories generate 49.9% of product revenue**; 17 categories add up to 79.7% (ABC curve). The leaders are health and beauty, watches and gifts, and bed, bath and table.
- **São Paulo accounts for 37.4% of revenue**, and the Southeast for 64.6%. States in the North and Northeast have higher tickets (R$181 to R$265) but low volume.

**Delivery and satisfaction**
- **6.8%** of delivered orders arrive after the promised date.
- **Delays crush the score:** customers who receive their order 7+ days early give an average of **4.31**. With a 1–3 day delay it drops to **3.29**; with **4–7 days, to 2.10, and 67.7% of scores are 1 or 2**; beyond 8 days it stays around **1.7**, with about 80% of scores at 1 or 2.
- **Delays are concentrated:** among the 424 sellers with at least 50 orders, the **worst 10% are late on 15.2%** of orders (score 3.86), vs. **0.9%** for the best 10% (score 4.34). The **worst 30% account for 53.9% of all delays**.

**Shipping**
- In the **North**, shipping averages **28.4%** of the order value and exceeds 30% in **40.6% of orders**. In the Southeast, the average is 19.5%, and only 16.9% of orders exceed 30%.
- By category, shipping weighs most on **electronics (35.9%)** and **telephony (30.0%)**: cheap items with fixed shipping costs.

**Customers**
- **Only 3.04% of customers buy again**, generating **2.98% of revenue**. For the Jan 2017–Feb 2018 cohorts, the 180-day repeat rate is **3.16%**.
- Returning customers take a median of **71 days** to place their second order.

**Payments and losses**
- **75.5%** of orders are paid by credit card. On cards, the ticket rises with installments: **R$100.80 paid in full** vs. **R$334.81 in 7+ installments**.
- Cancellations and unavailable orders total **1,182 orders (1.2%)** and **R$102.5k**. It is small, so it is not a priority.

## Business recommendations

1. **Tackle delays where they concentrate.** Delay is the main driver of review scores: from 4 days late, the average score falls below 2.1. Start with the **43 sellers in the worst decile (15.2% late)**, with dispatch-time targets and a review of the promised delivery date, and notify customers proactively when an order is at risk. Track: % late deliveries and % of 1–2 scores.
2. **Build a repeat-purchase program.** With 3% repeat customers, almost all revenue depends on acquisition. A post-purchase action around **day 60–70** (before the 71-day median to the second order), focused on the replenishment categories that lead revenue (health and beauty; bed, bath and table), is the cheapest way to grow now that revenue has plateaued in 2018.
3. **Lower the shipping burden in the North and Northeast.** With shipping above 30% of the order in 40.6% (North) and 34.8% (Northeast) of cases, it is worth testing subsidized shipping above a minimum ticket and prioritizing sellers closer to these regions, especially in electronics and telephony.

## Dashboard (Power BI)

<!-- Dashboard screenshots: add them to docs/img/ and reference them here after building the report. -->
> 🖼️ **Placeholder for the dashboard screenshots.** The full build guide (pages, visuals, DAX measures and theme) is in [`powerbi/README.md`](powerbi/README.md) (in Portuguese).

## Data and license

- **Source:** [Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle), published by Olist.
- **Data license:** [CC BY-NC-SA 4.0](https://creativecommons.org/licenses/by-nc-sa/4.0/): **non-commercial** use, with attribution and share-alike. The dataset is **not versioned** in this repository; `scripts/baixar_dados.sh` downloads it.
- **Privacy:** customer, seller and order IDs are anonymized at the source. Free-text review comments are not used in the model or exports; only the 1–5 score.

## Modeling: star schema

See the Mermaid diagram in the [Portuguese README](README.md#modelagem-esquema-estrela).

- **Two facts at different grains:** `fato_pedido` (1 row per order: payment, score, delivery) and `fato_item_pedido` (1 row per item: category and seller). This avoids double-counting order-level shipping or scores.
- **Customer = person** (`customer_unique_id`): Olist issues one `customer_id` per order, which would hide repeat purchases.
- **Cleaning rules**, documented in [`sql/init/02_modelo_estrela.sql`](sql/init/02_modelo_estrela.sql):
  - typed dates, with blanks converted to NULL;
  - standardized city names;
  - missing or untranslated categories handled;
  - duplicate reviews per order: the latest one is kept;
  - delivery metrics only for delivered orders.

## SQL queries

| File | Question | Techniques |
|---|---|---|
| 01_receita_mensal | Monthly evolution and growth | CTE, `LAG`, `SUM OVER (PARTITION BY)` |
| 02_pareto_categorias | Category concentration (ABC) | `RANK`, running % with `SUM OVER` |
| 03_receita_regiao_uf | Revenue by region and state | `ROW_NUMBER` per partition, share |
| 04_atraso_vs_avaliacao | Delay vs. review score | `CASE`, `FILTER`, `UNION ALL` |
| 05_peso_do_frete | Where shipping weighs | `PERCENTILE_CONT` (median), `HAVING` |
| 06_cohort_recompra | 90/180-day repeat rate by cohort | Cohort, `MIN OVER`, `bool_or` |
| 07_receita_recorrente | Repeat revenue and time between orders | `ROW_NUMBER`, `LAG`, median |
| 08_vendedores_risco | Delay concentration by seller | `NTILE` (deciles), `SUM OVER` |
| 09_pagamentos | Payment methods and installments | Aggregation, share |
| 10_cancelamentos | Losses from cancellations | `FILTER`, quarterly `LAG` |

## How to reproduce

Requirements: Docker (with Docker Compose), `make`, `curl` and `unzip`.

```bash
git clone https://github.com/arefosco/varejo-sql-powerbi.git
cd varejo-sql-powerbi
make subir      # downloads the dataset (~120 MB) and starts PostgreSQL; load and modeling run automatically
make testar     # validates row counts and unique keys
make analises   # runs the 10 queries and saves results to docs/resultados/
make exportar   # writes the star-schema CSVs to powerbi/dados/ (for Power BI)
```

The database is at `localhost:5433`, database `varejo`, user and password `varejo` (local example credentials; the port only accepts connections from the local machine, and the password can be changed with `POSTGRES_PASSWORD=... make subir`). To start over: `make recarregar`.

**Tested on 2026-12-04** (macOS, Docker 29.6, PostgreSQL 16): load and modeling took about 20 seconds, and all tests and queries ran with no errors.

## Tests

[`tests/validar_carga.sql`](tests/validar_carga.sql) fails if:
- any staging table does not have exactly the rows of the original CSVs;
- the facts lose or duplicate orders (99,441) or items (112,650);
- any business key is duplicated (order, item or customer);
- there is a price ≤ 0, negative shipping, a score outside 1–5, or an order without date or customer.

## Stack

PostgreSQL 16 · Docker Compose · SQL (CTEs, window functions, cohorts) · Power BI (DAX) · Make · Bash

## Limitations

- **No product cost:** margin and profit cannot be measured; the analysis uses revenue and shipping.
- **2016–2018 data from a single marketplace:** the patterns illustrate the method and do not reflect today's retail market.
- **Scores come from customers who answered the review.** Orders without a score (0.8%) are excluded from the satisfaction analysis.
- **Correlation, not causation:** the drop in score with delay is strong and consistent, but it does not control for other factors (product, seller, region).
- **Cancellations:** unavailable orders often have no items, so the lost value is underestimated.
- **Dashboard:** the `.pbix` is not in the repository; the report is built from the guide in `powerbi/`.

## License

Code under the [MIT license](LICENSE). Olist data under **CC BY-NC-SA 4.0**, not included in the repository (see [DATA_LICENSE.md](DATA_LICENSE.md)).
