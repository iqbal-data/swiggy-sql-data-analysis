
/* =============================================================================
   PROJECT   : Swiggy Restaurant Orders - End-to-End SQL Analysis
   DATABASE  : PostgreSQL
   AUTHOR    : Iqbal Danish
   -----------------------------------------------------------------------------
   OVERVIEW
   This project takes a raw Swiggy orders dataset and:
     1. Loads it into a staging table
     2. Validates and cleans the data (nulls, blanks, duplicates)
     3. Models it into a Star Schema (1 fact table + 5 dimension tables)
     4. Calculates business KPIs
     5. Runs deep-dive analysis (time trends, geography, restaurants, cuisines)

   STAR SCHEMA
                         dim_date
                            |
     dim_location ---- fact_orders ---- dim_restaurant
                         /      \
                dim_category   dim_dish
   ============================================================================= */


/* =============================================================================
   SECTION 1: STAGING TABLE & DATA LOAD
   ============================================================================= */

DROP TABLE IF EXISTS restaurant_orders;

CREATE TABLE restaurant_orders (
    state           TEXT,
    city            TEXT,
    order_date      DATE,
    restaurant_name TEXT,
    location        TEXT,
    category        TEXT,
    dish_name       TEXT,
    price_inr       REAL,
    rating          REAL,
    rating_count    INTEGER      -- INTEGER (not SMALLINT) to avoid overflow on large counts
);

-- Source file uses day-month-year format
SET datestyle = 'ISO, DMY';

ALTER TABLE restaurant_orders
ALTER COLUMN State TYPE TEXT,
ALTER COLUMN City TYPE TEXT,
ALTER COLUMN Restaurant_Name TYPE TEXT,
ALTER COLUMN Location TYPE TEXT,
ALTER COLUMN Category TYPE TEXT,
ALTER COLUMN Dish_Name TYPE TEXT;

-- Load the CSV (update the path to your local file).
-- Note: COPY reads from the database server; use \copy in psql for a client-side file.
COPY restaurant_orders
FROM 'H:\Portfolio Projects\sql python\Swiggy_Data (1).csv'
WITH (FORMAT CSV, HEADER TRUE, DELIMITER ',');

-- Quick preview
SELECT * FROM restaurant_orders LIMIT 10;


/* =============================================================================
   SECTION 2: DATA VALIDATION & CLEANING
   ============================================================================= */

-- 2.1 NULL CHECK: count missing values in every column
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

-- 2.2 BLANK / EMPTY STRING CHECK: text columns that are empty but not NULL
SELECT *
FROM restaurant_orders
WHERE TRIM(state)           = ''
   OR TRIM(city)            = ''
   OR TRIM(restaurant_name) = ''
   OR TRIM(location)        = ''
   OR TRIM(category)        = ''
   OR TRIM(dish_name)       = '';

-- 2.3 DUPLICATE CHECK: rows that are identical across all columns
SELECT
    state, city, order_date, restaurant_name, location,
    category, dish_name, price_inr, rating, rating_count,
    COUNT(*) AS duplicate_count
FROM restaurant_orders
GROUP BY
    state, city, order_date, restaurant_name, location,
    category, dish_name, price_inr, rating, rating_count
HAVING COUNT(*) > 1
ORDER BY duplicate_count DESC;

-- 2.4 DELETE DUPLICATES: keep the first copy of each row, remove the rest
--     (ctid is PostgreSQL's physical row identifier, used because the table has no primary key)
WITH ranked_rows AS (
    SELECT
        ctid,
        ROW_NUMBER() OVER (
            PARTITION BY state, city, order_date, restaurant_name, location,
                         category, dish_name, price_inr, rating, rating_count
            ORDER BY ctid
        ) AS rn
    FROM restaurant_orders
)
DELETE FROM restaurant_orders
WHERE ctid IN (
    SELECT ctid FROM ranked_rows WHERE rn > 1
);


/* =============================================================================
   SECTION 3: STAR SCHEMA - DIMENSION & FACT TABLES
   ============================================================================= */

-- Drop in dependency order so the script can be re-run safely
DROP TABLE IF EXISTS fact_orders;
DROP TABLE IF EXISTS dim_date;
DROP TABLE IF EXISTS dim_location;
DROP TABLE IF EXISTS dim_restaurant;
DROP TABLE IF EXISTS dim_category;
DROP TABLE IF EXISTS dim_dish;

-- 3.1 Date dimension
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

-- 3.2 Location dimension
CREATE TABLE dim_location (
    location_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    state       VARCHAR(100),
    city        VARCHAR(100),
    location    VARCHAR(200)
);

-- 3.3 Restaurant dimension
CREATE TABLE dim_restaurant (
    restaurant_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    restaurant_name VARCHAR(200)
);

-- 3.4 Category (cuisine) dimension
CREATE TABLE dim_category (
    category_id INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    category    VARCHAR(200)
);

-- 3.5 Dish dimension
CREATE TABLE dim_dish (
    dish_id   INT GENERATED ALWAYS AS IDENTITY PRIMARY KEY,
    dish_name VARCHAR(200)
);

-- 3.6 Fact table (one row per order record; holds measures + foreign keys)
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


/* =============================================================================
   SECTION 4: POPULATE DIMENSION TABLES
   ============================================================================= */

-- 4.1 Date dimension: derive calendar attributes from each distinct order date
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

-- 4.2 Location dimension
INSERT INTO dim_location (state, city, location)
SELECT DISTINCT state, city, location
FROM restaurant_orders;

-- 4.3 Restaurant dimension
INSERT INTO dim_restaurant (restaurant_name)
SELECT DISTINCT restaurant_name
FROM restaurant_orders;

-- 4.4 Category dimension
INSERT INTO dim_category (category)
SELECT DISTINCT category
FROM restaurant_orders;

-- 4.5 Dish dimension
INSERT INTO dim_dish (dish_name)
SELECT DISTINCT dish_name
FROM restaurant_orders;


/* =============================================================================
   SECTION 5: POPULATE FACT TABLE
   Each staging row is matched to its dimension keys.
   Location is joined on state + city + location to avoid duplicating rows.
   ============================================================================= */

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
                       AND dl.city            = s.city
                       AND dl.location        = s.location
JOIN dim_restaurant dr  ON dr.restaurant_name = s.restaurant_name
JOIN dim_category   dc  ON dc.category        = s.category
JOIN dim_dish       dsh ON dsh.dish_name      = s.dish_name;

-- Performance: index the foreign keys used in joins
CREATE INDEX idx_fact_date       ON fact_orders(date_id);
CREATE INDEX idx_fact_location   ON fact_orders(location_id);
CREATE INDEX idx_fact_restaurant ON fact_orders(restaurant_id);
CREATE INDEX idx_fact_category   ON fact_orders(category_id);
CREATE INDEX idx_fact_dish       ON fact_orders(dish_id);

-- Reconciliation check: both counts should match (no rows lost in the joins)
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


/* =============================================================================
   SECTION 6: KEY PERFORMANCE INDICATORS (KPIs)
   ============================================================================= */

-- 6.1 Total orders
SELECT COUNT(*) AS total_orders
FROM fact_orders;

-- 6.2 Total revenue (INR millions)
SELECT ROUND(SUM(price_inr) / 1000000, 2) AS total_revenue_inr_million
FROM fact_orders;

-- 6.3 Average dish price
SELECT ROUND(AVG(price_inr), 2) AS avg_dish_price
FROM fact_orders;

-- 6.4 Average rating
SELECT ROUND(AVG(rating), 2) AS avg_rating
FROM fact_orders;


/* =============================================================================
   SECTION 7: DEEP-DIVE ANALYSIS
   ============================================================================= */

/* ---------- 7A. TIME-BASED TRENDS ---------- */

-- 7.1 Monthly order trend
SELECT
    d.year,
    d.month,
    d.month_name,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.month, d.month_name
ORDER BY d.year, d.month;

-- 7.2 Quarterly order trend
SELECT
    d.year,
    d.quarter,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year, d.quarter
ORDER BY d.year, d.quarter;

-- 7.3 Yearly order trend
SELECT
    d.year,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY d.year
ORDER BY d.year;

-- 7.4 Orders by day of week (Monday to Sunday)
SELECT
    TO_CHAR(d.full_date, 'FMDay') AS day_name,
    COUNT(*)                      AS total_orders
FROM fact_orders f
JOIN dim_date d ON f.date_id = d.date_id
GROUP BY TO_CHAR(d.full_date, 'FMDay'), EXTRACT(ISODOW FROM d.full_date)
ORDER BY EXTRACT(ISODOW FROM d.full_date);


/* ---------- 7B. GEOGRAPHIC ANALYSIS ---------- */

-- 7.5 Top 10 cities by order volume
SELECT
    l.city,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_location l ON f.location_id = l.location_id
GROUP BY l.city
ORDER BY total_orders DESC
LIMIT 10;

-- 7.6 Revenue contribution by state (with % share of total)
SELECT
    l.state,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_location l USING (location_id)
GROUP BY l.state
ORDER BY total_orders DESC;


/* ---------- 7C. RESTAURANT, CATEGORY & DISH ANALYSIS ---------- */

-- 7.7 Top 10 restaurants by order volume
SELECT
    r.restaurant_name,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_restaurant r ON f.restaurant_id = r.restaurant_id
GROUP BY r.restaurant_name
ORDER BY total_orders DESC
LIMIT 10;

-- 7.8 Top 20 categories by order volume
SELECT
    c.category,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_category c ON f.category_id = c.category_id
GROUP BY c.category
ORDER BY total_orders DESC
LIMIT 20;

-- 7.9 Top 20 most-ordered dishes
SELECT
    dsh.dish_name,
    COUNT(*) AS total_orders
FROM fact_orders f
JOIN dim_dish dsh USING (dish_id)
GROUP BY dsh.dish_name
ORDER BY total_orders DESC
LIMIT 20;

-- 7.10 Cuisine performance: order volume vs. average rating
SELECT
    c.category,
    COUNT(*) AS total_orders,
    ROUND(AVG(f.rating), 2) AS avg_rating
FROM fact_orders f
JOIN dim_category c USING (category_id)
GROUP BY c.category
ORDER BY avg_rating DESC;

/* ---------- 7D. PRICE & RATING DISTRIBUTION ---------- */

-- 7.11 Orders by price range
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

-- 7.12 Rating distribution
SELECT
    rating,
    COUNT(*) AS total_orders
FROM fact_orders
GROUP BY rating
ORDER BY rating DESC;

/* ============================================================== */
