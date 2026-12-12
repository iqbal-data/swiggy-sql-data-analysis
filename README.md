# 🍽️ Swiggy Restaurant Data Analysis using SQL (PostgreSQL)

![SQL](https://img.shields.io/badge/SQL-PostgreSQL-blue) ![Data Modeling](https://img.shields.io/badge/Data%20Modeling-Star%20Schema-orange) ![Status](https://img.shields.io/badge/Status-Completed-brightgreen)

## 📌 Introduction

Online food delivery is one of the fastest-growing sectors in India, and platforms like Swiggy generate huge amounts of data about restaurants, dishes, prices and customer ratings.

This project takes a raw Swiggy restaurant dataset and turns it into a clean, analysis-ready **star schema** in PostgreSQL. I then used SQL to calculate business KPIs and uncover trends across **time, geography, cuisine, price and customer ratings**.

**Why it matters:** the insights help answer where demand is highest, which cuisines and dishes perform best, and how pricing relates to customer satisfaction.

---

## 📂 Dataset File

- **File name:** `Swiggy_Data.csv`
- **Source:** *(add your link here, e.g. Kaggle / data source)*
- **SQL script:** [`Swiggy_db.sql`](./Swiggy_db.sql) contains the full pipeline (table creation, cleaning, modelling and analysis).

---

## ❓ Questions to Solve

1. How many orders and how much revenue does the dataset represent?
2. How do orders trend by **month, quarter, year and day of week**?
3. Which **cities and states** contribute the most orders?
4. Which **restaurants, cuisines (categories) and dishes** are most popular?
5. Which cuisines have the **best customer ratings**?
6. How are orders spread across **price ranges**?
7. How are **customer ratings** distributed?

---

## 🛠️ Skills & Tools Used

| Area | Details |
|---|---|
| Database | PostgreSQL |
| Language | SQL |
| Data Cleaning | NULL checks, blank-string checks, duplicate detection & removal (`ROW_NUMBER`, `ctid`) |
| Data Modeling | Star schema (1 fact table + 5 dimension tables), primary & foreign keys, identity columns |
| Analysis | Aggregations, `JOIN`s, `CTE`s, window functions, `CASE WHEN` bucketing, date functions (`EXTRACT`, `TO_CHAR`) |
| Data Loading | `COPY` command, `datestyle` handling |

---

## 🗃️ Dataset Contains

| Column | Type | Description |
|---|---|---|
| State | Text | State of the restaurant |
| City | Text | City of the restaurant |
| Order_Date | Date | Date of the order |
| Restaurant_Name | Text | Name of the restaurant |
| Location | Text | Area / locality within the city |
| Category | Text | Cuisine / food category |
| Dish_Name | Text | Name of the dish |
| Price_INR | Real | Price of the dish in INR |
| Rating | Real | Average customer rating |
| Rating_Count | Integer | Number of ratings received |

---

## 🧱 Data Model (Star Schema)

```
                 dim_date
                    |
dim_location --- fact_orders --- dim_restaurant
                    |
        dim_category   dim_dish
```

- **Fact table:** `fact_orders` (price, rating, rating_count + foreign keys)
- **Dimensions:** `dim_date`, `dim_location`, `dim_restaurant`, `dim_category`, `dim_dish`

---

## 📊 KPI Headline

| KPI | Definition |
|---|---|
| **Total Orders** | Number of records in `fact_orders` |
| **Total Revenue (INR Million)** | Sum of `price_inr` ÷ 1,000,000 |
| **Average Dish Price** | Average of `price_inr` |
| **Average Rating** | Average of `rating` |

> *Add your actual values here after running the queries, for example: Total Orders: `XXXX` · Revenue: `₹X.XX M` · Avg Price: `₹XXX` · Avg Rating: `X.X`*

---

## 🔍 Analysis

The project followed these steps:

1. **Data Loading:** created `restaurant_orders` and imported the CSV using `COPY`.
2. **Data Validation & Cleaning**
   - Checked NULL values in every column
   - Checked blank / empty strings
   - Identified duplicates using `GROUP BY ... HAVING COUNT(*) > 1`
   - Removed duplicates using a CTE with `ROW_NUMBER()` and `ctid`
3. **Data Modeling:** built dimension tables and a central fact table using surrogate keys.
4. **KPI Calculation:** orders, revenue, average price, average rating.
5. **Deep-Dive Analysis:** time trends, geography, restaurants, cuisines, dishes, price ranges and rating distribution.

---

## 📈 Every KPI in Depth & Insights

### 1. Total Orders
- **Method:** `COUNT(*)` on `fact_orders`.
- **Insight:** *(add your result and what it says about the scale of the data)*

### 2. Total Revenue (INR Million)
- **Method:** `SUM(price_inr) / 1,000,000`.
- **Insight:** *(add your result)*

### 3. Average Dish Price
- **Method:** `AVG(price_inr)`.
- **Insight:** *(e.g. whether the typical dish is budget, mid-range or premium)*

### 4. Average Rating
- **Method:** `AVG(rating)`.
- **Insight:** *(e.g. overall customer satisfaction level)*

### 5. Time Trends (Monthly / Quarterly / Yearly / Day of Week)
- **Method:** joined the fact table with `dim_date` and grouped by period.
- **Insight:** *(peak months, strongest quarter, busiest weekday, weekend vs weekday demand)*

### 6. Geographic Analysis (Top 10 Cities, State Contribution)
- **Method:** joined with `dim_location`, grouped by city and state.
- **Insight:** *(top cities and states, concentration of demand)*

### 7. Restaurant, Category & Dish Popularity
- **Method:** ranked restaurants, categories and dishes by order count.
- **Insight:** *(top restaurants, the most loved cuisines, the most ordered dishes)*

### 8. Cuisine Performance (Orders + Average Rating)
- **Method:** combined order volume with average rating per category.
- **Insight:** *(cuisines that are both popular and highly rated, vs popular but poorly rated)*

### 9. Price Range Analysis
- **Method:** `CASE WHEN` buckets: Under 100, 100-199, 200-299, 300-499, 500+.
- **Insight:** *(which price band drives the most orders)*

### 10. Rating Distribution
- **Method:** grouped records by rating value.
- **Insight:** *(how ratings cluster, and whether customers rate generously)*

---

## 💡 Key Insights

*(Replace with your real findings. Suggested format:)*

- 📍 Top cities by order volume: `...`
- 🍛 Most popular cuisine: `...`
- 🥘 Most ordered dish: `...`
- 💰 Most popular price range: `...`
- ⭐ Highest rated cuisine: `...`
- 📅 Busiest day / month: `...`

---

## 🚧 Challenges Faced

- **Date format issues:** dates in `DD-MM-YYYY` format needed `SET datestyle = 'ISO, DMY'` before loading.
- **Column size limits:** `VARCHAR(50)` was too small for some text, so columns were changed to `TEXT`.
- **Duplicate records:** the data had no unique order ID, so duplicates had to be found by comparing every column.
- **Join errors while building the fact table:** joining on the wrong columns (and joining on city/state only) caused errors and duplicated rows, which taught me to validate row counts after every join.
- **File import path:** `COPY` reads from the database server's file system, so file permissions and paths needed care.

---

## 🚀 Recommendations to Improve

- 🏙️ **Expand in high-demand cities** and run targeted offers in low-order cities.
- 🍕 **Promote top cuisines and dishes** with featured placements and combo deals.
- ⭐ **Work with low-rated but high-volume restaurants** to improve quality, since they have the biggest impact on customer experience.
- 💸 **Price strategy:** focus on the price band with the most orders and use discounts to move customers up to higher bands.
- 📆 **Run promotions on slow days / months** to even out demand.
- 🧾 **Collect a unique Order ID and customer ID** to enable repeat-customer and retention analysis.

---

## ✅ Conclusion

This project shows an end-to-end SQL workflow: raw data → cleaning → star schema → KPI reporting → business insights. The analysis highlights where demand is concentrated, which cuisines and dishes lead, and how price and ratings relate to customer behavior. The same model can easily be connected to **Power BI / Tableau** for dashboards.

---

## ⬇️ How to Download and Use This Project

1. **Clone the repository**
   ```bash
   git clone https://github.com/<your-username>/<your-repo-name>.git
   cd <your-repo-name>
   ```
2. **Install PostgreSQL** and a client such as pgAdmin or DBeaver.
3. **Create a database**
   ```sql
   CREATE DATABASE swiggy_analysis;
   ```
4. **Download the dataset** (`Swiggy_Data.csv`) and place it in a folder the PostgreSQL server can read.
5. **Update the file path** in the `COPY` command inside `Swiggy_db.sql`.
6. **Run the script step by step** (the script is commented, so uncomment each section as you go):
   - Create table → load data → clean data → build dimensions → build fact table → run KPIs and analysis.
7. **Explore the results** and edit the queries for your own questions.

---

## 👤 About Me

Hi, I'm **[Your Name]**, an aspiring **Data Analyst** who enjoys turning raw data into clear, useful insights. I work with **SQL, Excel, Power BI and Python** and I'm looking for opportunities where I can apply my skills to real business problems.

- 🔗 LinkedIn: *[your link]*
- 📧 Email: *[your email]*
- 💻 GitHub: *[your link]*

⭐ If you found this project helpful, please give it a star!
