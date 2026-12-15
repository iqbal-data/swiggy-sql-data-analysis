# 🍽️ Swiggy Analysis (PostgreSQL)

![SQL](https://img.shields.io/badge/SQL-PostgreSQL-blue) ![Data Modeling](https://img.shields.io/badge/Data%20Modeling-Star%20Schema-orange) ![Status](https://img.shields.io/badge/Status-Completed-brightgreen)

Online food delivery is one of the fastest-growing sectors in India, and platforms like Swiggy generate huge amounts of data about restaurants, dishes, prices and customer ratings.

This project takes a raw Swiggy restaurant dataset and turns it into a clean, analysis-ready **star schema** in PostgreSQL. I then used SQL to calculate business KPIs and uncover trends across **time, geography, cuisine, price and customer ratings**.

**Why it matters:** the insights help answer where demand is highest, which cuisines and dishes perform best, and how pricing relates to customer satisfaction.

---

## 📂 Dataset File

- **File name:** `Swiggy_Data.csv`
- **Source:** **In This Repository**
- **SQL script:** [`Swiggy_analysis.sql`](./Swiggy_db.sql) contains the full pipeline (table creation, cleaning, modelling and analysis).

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
| **Total Orders** | 6.31 M |
| **Total Revenue (INR Million)** | ₹ 125.50 Million |
| **Average Dish Price** | ₹ 268.50 |
| **Average Rating** | 4.34 |

---

## 🔍 Analysis

The project followed these steps:

1. **Data Loading:** created `restaurant_orders` and imported the CSV using `COPY`. Here is Breakdown
   ```sql
   --CRETE TABLE
   
   CREATE TABLE restaurant_orders (
    State           VARCHAR(50),
    City            VARCHAR(50),
    Order_Date      DATE,
    Restaurant_Name VARCHAR(50),
    Location        VARCHAR(50),
    Category        VARCHAR(50),
    Dish_Name       VARCHAR(50),
    Price_INR       REAL,
    Rating          REAL,
    Rating_Count    INTEGER    
    );
   
   --Change Order_Date type For not getting any error
   SET datestyle = 'ISO, DMY';

   ALTER TABLE restaurant_orders
   ALTER COLUMN State TYPE TEXT,
   ALTER COLUMN City TYPE TEXT,
   ALTER COLUMN Restaurant_Name TYPE TEXT,
   ALTER COLUMN Location TYPE TEXT,
   ALTER COLUMN Category TYPE TEXT,
   ALTER COLUMN Dish_Name TYPE TEXT;

   --Inserting Data Into Table
   COPY restaurant_orders
   FROM 'H:\Swiggy_Data (1).csv'
   WITH (
         FORMAT CSV,
         HEADER TRUE,
         DELIMITER ','
   );
   ```
3. **Data Validation & Cleaning**
   - Checked NULL values in every column
    ```sql
    SELECT
      COUNT(*) FILTER (WHERE state           IS NULL) AS null_state,
      COUNT(*) FILTER (WHERE city            IS NULL) AS null_city,
      COUNT(*) FILTER (WHERE order_date      IS NULL) AS null_order_date,
      COUNT(*) FILTER (WHERE restaurant_name IS NULL) AS null_restaurant_name,
      COUNT(*) FILTER (WHERE location        IS NULL) AS null_location,
      COUNT(*) FILTER (WHERE category        IS NULL) AS null_category,
      COUNT(*) FILTER (WHERE dish_name       IS NULL) AS null_dish_name,
      COUNT(*) FILTER (WHERE price_inr       IS NULL) AS null_price_inr,
      COUNT(*) FILTER (WHERE rating          IS NULL) AS null_rating,
      COUNT(*) FILTER (WHERE rating_count    IS NULL) AS null_rating_count
   FROM restaurant_orders;
    ```
   - Checked blank / empty strings
   - Identified duplicates using `GROUP BY ... HAVING COUNT(*) > 1` Breakdown:
    ```sql
   SELECT *
   FROM restaurant_orders
   WHERE TRIM(state)            = ''
       OR TRIM(city)            = ''
       OR TRIM(restaurant_name) = ''
       OR TRIM(location)        = ''
       OR TRIM(category)        = ''
       OR TRIM(dish_name)       = '';
    ```
   - Removed duplicates using a CTE with `ROW_NUMBER()` and `ctid`
     ```sql
     WITH ranked_rows AS (
     SELECT
        ctid,
        ROW_NUMBER() OVER (
            PARTITION BY state, city, order_date, restaurant_name, location,
                         category, dish_name, price_inr, rating, rating_count
            ORDER BY ctid
           ) AS rn
        FROM restaurant_orders
     ) DELETE FROM restaurant_orders
     WHERE ctid IN (
          SELECT ctid FROM ranked_rows WHERE rn > 1
     );
     ```
4. **Data Modeling:** built dimension tables and a central fact table using surrogate keys.
   ```sql
   -- Drop in dependency order so the script can be re-run safely
   DROP TABLE IF EXISTS fact_orders;
   DROP TABLE IF EXISTS dim_date;
   DROP TABLE IF EXISTS dim_location;
   DROP TABLE IF EXISTS dim_restaurant;
   DROP TABLE IF EXISTS dim_category;
   DROP TABLE IF EXISTS dim_dish;

   --Date dimension
   CREATE TABLE dim_date (
      date_id    INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
      full_date  DATE,
      year       INT,
      month      INT,
      month_name VARCHAR(20),
      quarter    INT,
      day        INT,
      week       INT
   );

   --Location dimension
   CREATE TABLE dim_location (
      location_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
      state       VARCHAR(100),
      city        VARCHAR(100),
      location    VARCHAR(200)
   );

   --Restaurant dimension
   CREATE TABLE dim_restaurant (
    restaurant_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    restaurant_name VARCHAR(200)
   );

   --Category (cuisine) dimension
   CREATE TABLE dim_category (
    category_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category    VARCHAR(200)
   );

   --Dish dimension
   CREATE TABLE dim_dish (
    dish_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dish_name VARCHAR(200)
   );

   --Fact table (one row per order record; holds measures + foreign keys)
   CREATE TABLE fact_orders (
    order_id      INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    date_id       INT,
    price_inr     DECIMAL(10,2),
    rating        DECIMAL(4,2),
    rating_count  INT,
    location_id   INT,
    restaurant_id INT,
    category_id   INT,
    dish_id       INT,

    FOREIGN KEY (date_id)       REFERENCES dim_date(date_id),
    FOREIGN KEY (location_id)   REFERENCES dim_location(location_id),
    FOREIGN KEY (restaurant_id) REFERENCES dim_restaurant(restaurant_id),
    FOREIGN KEY (category_id)   REFERENCES dim_category(category_id),
    FOREIGN KEY (dish_id)       REFERENCES dim_dish(dish_id)
   );


   --Date dimension: derive calendar attributes from each distinct order date
   INSERT INTO dim_date (full_date, year, month, month_name, quarter, day, week)
   SELECT DISTINCT
     order_date,
     EXTRACT(YEAR    FROM order_date)::INT,
     EXTRACT(MONTH   FROM order_date)::INT,
     TO_CHAR(order_date, 'FMMonth'),
     EXTRACT(QUARTER FROM order_date)::INT,
     EXTRACT(DAY     FROM order_date)::INT,
     EXTRACT(WEEK    FROM order_date)::INT
       FROM restaurant_orders
       WHERE order_date IS NOT NULL;

   --Location dimension
   INSERT INTO dim_location (state, city, location)
   SELECT DISTINCT state, city, location
   FROM restaurant_orders;

   --Restaurant dimension
   INSERT INTO dim_restaurant (restaurant_name)
   SELECT DISTINCT restaurant_name
   FROM restaurant_orders;

   --Category dimension
   INSERT INTO dim_category (category)
   SELECT DISTINCT category
   FROM restaurant_orders;

   --Dish dimension
   INSERT INTO dim_dish (dish_name)
   SELECT DISTINCT dish_name
   FROM restaurant_orders;


   INSERT INTO fact_orders (
    date_id, price_inr, rating, rating_count,
    location_id, restaurant_id, category_id, dish_id
   )
   SELECT
      dd.date_id,
      s.price_inr,
      s.rating,
      s.rating_count,
      dl.location_id,
      dr.restaurant_id,
      dc.category_id,
      dsh.dish_id
   FROM restaurant_orders s
   JOIN dim_date       dd  ON dd.full_date       = s.order_date
   JOIN dim_location   dl  ON dl.state           = s.state
                       AND dl.city               = s.city
                       AND dl.location           = s.location
   JOIN dim_restaurant dr  ON dr.restaurant_name = s.restaurant_name
   JOIN dim_category   dc  ON dc.category        = s.category
   JOIN dim_dish       dsh ON dsh.dish_name      = s.dish_name;

   -- Performance: index the foreign keys used in joins
   CREATE INDEX idx_fact_date       ON fact_orders(date_id);
   CREATE INDEX idx_fact_location   ON fact_orders(location_id);
   CREATE INDEX idx_fact_restaurant ON fact_orders(restaurant_id);
   CREATE INDEX idx_fact_category   ON fact_orders(category_id);
   CREATE INDEX idx_fact_dish       ON fact_orders(dish_id);

   -- Reconciliation check: both counts should match (no rows lost in the        joins)
   SELECT
     (SELECT COUNT(*) FROM restaurant_orders) AS staging_rows,
     (SELECT COUNT(*) FROM fact_orders)       AS fact_rows;

   -- Preview the fully joined model
   SELECT
    f.order_id, d.full_date, l.state, l.city, l.location,
    r.restaurant_name, c.category, dsh.dish_name,
    f.price_inr, f.rating, f.rating_count
        FROM fact_orders f
    JOIN dim_date       d   ON f.date_id       = d.date_id
    JOIN dim_location   l   ON f.location_id   = l.location_id
    JOIN dim_restaurant r   ON f.restaurant_id = r.restaurant_id
    JOIN dim_category   c   ON f.category_id   = c.category_id
    JOIN dim_dish       dsh ON f.dish_id       = dsh.dish_id
   LIMIT 10;
   
   ```
6. **KPI Calculation:** orders, revenue, average price, average rating (Explained In Detailed Below) .
7. **Deep-Dive Analysis:** time trends, geography, restaurants, cuisines, dishes, price ranges and rating distribution (Explained In Detailed Below) .

---

## 📈 Every KPI in Depth & Insights

### 1. Total Orders
```sql
  SELECT
    COUNT(*) AS total_orders
  FROM fact_orders;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/total_orders.png" alt="Bank Loan KPI Summary" width="120">
</p>

### 2. Total Revenue (INR Million)
```sql
SELECT
    ROUND(SUM(price_inr)::NUMERIC / 1000000, 2)
        AS total_revenue_inr_million
FROM fact_orders;
```
- **Insight:**  <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/total_revenue.png" alt="Bank Loan KPI Summary" width="160">
</p>

### 3. Average Dish Price
```sql
SELECT
    ROUND(AVG(price_inr)::NUMERIC, 2) AS avg_dish_price
FROM fact_orders;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/avg_dish_price.png" alt="Bank Loan KPI Summary" width="139">
</p>

### 4. Average Rating
```sql
SELECT
    ROUND(AVG(rating), 2) AS avg_rating
FROM fact_orders;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/avg_rating.png" alt="Bank Loan KPI Summary" width="119">
</p>

### 5. Time Trends (Monthly / Quarterly / Yearly / Weekly)
```sql
--Monthly_Trend
SELECT
    d.year,
    d.month,
    d.month_name,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_date d
    ON f.date_id = d.date_id
GROUP BY
    d.year, d.month, d.month_name
ORDER BY
    d.year, d.month;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/monthly.png" alt="Bank Loan KPI Summary" width="289">
</p>

```sql
--Quarterly_Trend
SELECT
    d.year,
    d.quarter,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_date d
    ON f.date_id = d.date_id
GROUP BY
    d.year, d.quarter
ORDER BY
    d.year, d.quarter;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/quarterly.png" alt="Bank Loan KPI Summary" width="249">
</p>

```sql
--Yearly_Trend
SELECT
    d.year,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_date d
    ON f.date_id = d.date_id
GROUP BY d.year
ORDER BY d.year;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/yearly.png" alt="Bank Loan KPI Summary" width="209">
</p>

```sql
--Weekly_Trend
SELECT
    TO_CHAR(d.full_date, 'FMDay') AS day_name,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_date d USING (date_id)
GROUP BY day_name, EXTRACT(ISODOW FROM d.full_date)
ORDER BY EXTRACT(ISODOW FROM d.full_date);
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/weekly.png" alt="Bank Loan KPI Summary" width="209">
</p>

### 6. Geographic Analysis (Top 10 Cities, State Contribution)
```sql
--Top 10 cities by order volume
SELECT
    l.city,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_location l USING (location_id)
GROUP BY l.city
ORDER BY total_orders DESC
LIMIT 10;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/top10_city.png" alt="Bank Loan KPI Summary" width="225">
</p>

```sql
--Revenue Contribution by state
SELECT
    l.state,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_location l USING (location_id)
GROUP BY l.state
ORDER BY total_orders DESC;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/state_distribution.png" alt="Bank Loan KPI Summary" width="225">
</p>

### 7. Restaurant, Category & Dish Popularity
```sql
--Top 10 Restaurant by orders  
SELECT
    r.restaurant_name,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_restaurant r USING (restaurant_id)
GROUP BY r.restaurant_name
ORDER BY total_orders DESC
LIMIT 10;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/top10_hotel.png" alt="Bank Loan KPI Summary" width="255">

```sql
--Top category by orders
SELECT
    c.category,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_category c ON f.category_id = c.category_id
GROUP BY c.category
ORDER BY total_orders DESC
LIMIT 20;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/top_category.png" alt="Bank Loan KPI Summary" width="259">

```sql
--Most order dish
SELECT
    dsh.dish_name,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_dish dsh USING (dish_id)
GROUP BY dsh.dish_name
ORDER BY total_orders DESC
LIMIT 20;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/most_order_dish.png" alt="Bank Loan KPI Summary" width="273">
  
### 8. Cuisine Performance (Orders + Average Rating)
```sql
--Cuisine Performance (Orders + Average Rating)
SELECT
    c.category,
    COUNT(*) AS total_orders,
    ROUND(AVG(f.rating), 2) AS avg_rating
FROM fact_orders f
JOIN dim_category c USING (category_id)
GROUP BY c.category
ORDER BY avg_rating DESC;
```
- **Insight:**  <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/Cuisine%20Performance.png" alt="Bank Loan KPI Summary" width="310">

### 9. Price Range Analysis
```sql
SELECT
    CASE
        WHEN price_inr < 100 THEN '1. Under 100'
        WHEN price_inr < 200 THEN '2. 100-199'
        WHEN price_inr < 300 THEN '3. 200-299'
        WHEN price_inr < 500 THEN '4. 300-499'
        ELSE                      '5. 500+'
    END AS price_range,
    COUNT(*) AS total_orders
FROM fact_orders
GROUP BY price_range
ORDER BY price_range;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/price_range.png" alt="Bank Loan KPI Summary" width="195">

### 10. Rating Distribution
```sql
SELECT
    rating,
    COUNT(*) AS rating_count
FROM fact_orders
GROUP BY rating
ORDER BY rating_count DESC;
```
- **Insight:** <p align="left">
  <img src="https://github.com/iqbal-data/swiggy-sql-data-analysis/blob/main/Images/rating_count.png" alt="Bank Loan KPI Summary" width="195">

---

## 💡 Key Insights

- 📍 Top cities by order volume: `Bengaluru`
- 🍛 Most popular cuisine: `Recommended`
- 🥘 Most ordered dish: `Choco Lava Cake`
- 💰 Most popular price range: `100-199`
- ⭐ Highest rated cuisine: `Desi Ghee Namkeens`
- 📅 Busiest day: `Saturday`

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

1. **Download the repository**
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

### Repository structure
```

├── images/                         # Analysis screenshots
├── README.md                       # Project documentation
├── Swiggy_Data                     # raw_data
└── Swiggy_analysis.sql             # SQL Queries 
```

---

## 👋 About Me

Hi, I'm **Iqbal Danish**, an aspiring **Data Analyst** passionate about turning raw data into clear, decision-ready insights.

- 🎓 **Background:** Currently pursuing a Bachelor of Business Administration (BBA)
- 🛠️ **Skills:** Excel, Statistics, Power BI, Python, SQL, and Interactive Dashboard Creation
- 💼 **Interests:** Data Analytics, Business Intelligence, Data Storytelling, and Retail/E-commerce Operations
- 🎯 **Currently:** Looking for a **Data Analyst** role.

**Let's connect**

- 💼 LinkedIn: _[your-linkedin-url]_
- 🐙 GitHub: _[your-github-url]_
- 📧 Email: _[your-email]_

⭐ *If you found this project helpful, please consider giving the repository a star!*
