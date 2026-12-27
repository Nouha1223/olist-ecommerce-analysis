# 🛒 Brazilian E-commerce Analysis (Olist)

[![tests](https://github.com/Nouha1223/olist-ecommerce-analysis/actions/workflows/ci.yml/badge.svg)](https://github.com/Nouha1223/olist-ecommerce-analysis/actions)

Analysis of **96,478 delivered orders** from Olist, a Brazilian marketplace (2016–2018): data cleaning, SQL, visualisation and business recommendations.

![Review scores of late and on-time orders](images/late_vs_reviews.png)

## 💼 Summary
- **Late orders score 2.27 stars on average, against 4.29 for on-time orders.** 54% of late orders get a 1-star review, against 7%.
- **Lateness comes in waves.** 6.8% of orders are late, and three months (Nov 2017, Feb and Mar 2018) hold 48% of them.
- **Customers rarely come back.** Only 3.0% ordered more than once.

## 🎯 Business questions
Olist connects small sellers to large marketplaces. I used its sales data to answer five questions:

| Question | Finding |
|---|---|
| How do sales evolve? | Revenue grew by 141% (Jan–Aug 2018 vs Jan–Aug 2017), then levelled off during 2018. Peak in November 2017 (Black Friday). |
| Which categories bring the most revenue? | Health & beauty (1.23M BRL). The top 5 of 74 categories bring 40% of revenue. |
| How fast are deliveries? | 12.6 days on average, from 8.8 in São Paulo to 29.4 in Roraima. 6.8% arrive after the promised day. |
| Do late deliveries hurt reviews? | Yes, strongly associated: 2.27 vs 4.29 stars, and the gap appears in every large state. |
| Do customers come back? | 3.0% do; 4.0% among customers followed for at least 6 months. |

![Late orders by month](images/late_by_month.png)

![Delivery time and late rate by state](images/delivery_by_state.png)

## 💡 Recommendations
1. **Prepare the peaks.** Reserve carrier capacity before Black Friday, and lengthen delivery estimates when late rates start to rise.
2. **Start with Rio de Janeiro.** It holds 23% of late orders with only 13% of all orders.
3. **Test a second-order offer.** 97% of customers buy once: A/B test a follow-up offer after a successful delivery.

## 🛠️ Method
- **Cleaning** ([`01_data_cleaning.ipynb`](notebooks/01_data_cleaning.ipynb)): 6 tables joined into one, one review kept per order, delivered orders only.
- **Analysis** ([`02_analysis.ipynb`](notebooks/02_analysis.ipynb)): pandas, matplotlib and seaborn.
- **SQL** ([`queries.sql`](sql/queries.sql), [`advanced_queries.sql`](sql/advanced_queries.sql)): the same questions in DuckDB, plus window functions, RFM segmentation, cohort retention and seller performance.
- **Quality checks** ([`quality.py`](src/olist/quality.py)): duplicates, impossible dates, invalid prices and scores. Unit tests run on every push.

**A detail that changes the result:** estimated delivery dates are stored at midnight. Comparing raw timestamps marks 1,292 orders delivered *on the promised day* as late, and inflates the late rate from 6.8% to 8.1%. I compare calendar days instead.

## ⚠️ Limitations
- This is observational data: late delivery and low scores go together, but other causes may contribute.
- The data stops in 2018 and contains no costs, so I cannot estimate profit.

## ▶️ How to run
```bash
git clone https://github.com/Nouha1223/olist-ecommerce-analysis.git
cd olist-ecommerce-analysis
pip install -r requirements.txt
pip install -e .
# download the data into data/ (see data/README.md)
jupyter notebook                              # run 01, then 02
python -m olist.quality                       # data quality report
python -m olist.run_sql sql/queries.sql       # SQL results
pytest
```

## 📦 Data
[Brazilian E-Commerce Public Dataset by Olist](https://www.kaggle.com/datasets/olistbr/brazilian-ecommerce) (Kaggle, CC BY-NC-SA 4.0). The files are not stored here: see [`data/README.md`](data/README.md).

## 👤 Author
**Nouha Daagi**, Data Science student (M2, ENSI, Tunisia) · [LinkedIn](https://www.linkedin.com/in/nouha-daagi)
