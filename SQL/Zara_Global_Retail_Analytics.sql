--  ZARA GLOBAL RETAIL ANALYTICS
-- =================================================
-- TASK 1: DATABASE CREATION
 -- =================================================
 
 -- Creating the Zara Retail Database
CREATE DATABASE zara_retail;

-- Selecting the database
USE zara_retail;

-- Checking the selected database
select database();


-- =================================================
-- TASK 2: DATA IMPORT
-- =================================================
-- Imported  the Customers CSV file into MySQL using Python and Checking the imported Customers table

SELECT COUNT(*) AS Total_Customers
FROM customers;

SELECT *
FROM customers
LIMIT 10;

-- Imported  the Products CSV file into MySQL using Python and Checking the imported Products table
SELECT COUNT(*) AS Total_Products
FROM products;

SELECT *
FROM products
LIMIT 10;


-- Imported  the Stores CSV file into MySQL using Python and Checking the imported Stores table
SELECT COUNT(*) AS Total_Stores
FROM stores;

SELECT *
FROM stores
LIMIT 10;

-- Imported  the Employee CSV file into MySQL using Python and Checking the imported Employee table
SELECT COUNT(*) AS Total_Employees
FROM employees;

SELECT *
FROM employees
LIMIT 10;

-- Imported  the Discount CSV file into MySQL using Python and Checking the imported Discount table
SELECT COUNT(*) AS Total_Discounts
FROM discounts;

SELECT *
FROM discounts
LIMIT 10;

-- Using LOAD DATA INFILE 
SHOW VARIABLES LIKE 'local_infile';

SHOW VARIABLES LIKE 'secure_file_priv';

SET GLOBAL local_infile = 1;

-- Verify the setting
SHOW VARIABLES LIKE 'local_infile';


-- The large Transactions CSV will be loaded separately
-- CREATING TRANSACTIONS TABLE
CREATE TABLE transactions (

    invoice_id VARCHAR(50),
    line INT,
    customer_id INT,
    product_id INT,
    size VARCHAR(20),
    color VARCHAR(50),
    unit_price DECIMAL(10,2),
    quantity INT,
    transaction_date DATETIME,
    discount DECIMAL(5,2),
    line_total DECIMAL(12,2),
    store_id INT,
    employee_id INT,
    currency VARCHAR(10),
    currency_symbol VARCHAR(10),
    sku VARCHAR(100),
    transaction_type VARCHAR(30),
    payment_method VARCHAR(50),
    invoice_total DECIMAL(12,2)

);
DESCRIBE transactions;


-- # LOADING TRANSACTIONS DATA #
LOAD DATA  INFILE                                     -- Reads the CSV directly from  computer
'C:/ProgramData/MySQL/MySQL Server 8.0/Uploads/transactions.csv'
INTO TABLE transactions										-- Loads records into the transactions table
CHARACTER SET utf8mb4
FIELDS TERMINATED BY ','									-- Identifies comma-separated columns
ENCLOSED BY '"'												-- Handles values enclosed in double quotes
LINES TERMINATED BY '\n'								
IGNORE 1 ROWS												-- Skips the CSV header
(
    invoice_id,
    line,
    customer_id,
    product_id,
    size,
    color,
    unit_price,
    quantity,
    transaction_date,
    discount,
    line_total,
    store_id,
    employee_id,
    currency,
    currency_symbol,
    sku,
    transaction_type,
    payment_method,
    invoice_total
);


-- ### VERIFYING TRANSACTIONS DATA ### 
SELECT COUNT(*) AS Total_Transactions
FROM transactions;

-- Checking the first 10 transaction records
SELECT *
FROM transactions
LIMIT 10;

-- Checking transaction types
SELECT DISTINCT transaction_type
FROM transactions;

-- Checking the transaction date range
SELECT
    MIN(transaction_date) AS First_Transaction,
    MAX(transaction_date) AS Last_Transaction
FROM transactions;


-- =================================================
-- TASK 3: CREATING EXCHANGE RATES TABLE
-- =================================================
-- Creating the exchange rates table
CREATE TABLE exchange_rates (
    currency VARCHAR(10) PRIMARY KEY,
    usd_rate DECIMAL(10,4)
);

-- Inserting fixed USD conversion rates
INSERT INTO exchange_rates (currency, usd_rate)
VALUES('USD', 1.00),
    ('EUR', 1.08),
    ('GBP', 1.27),
    ('CNY', 0.14);

-- VERIFY EXCHANGE RATES TABLE
SELECT *
FROM exchange_rates;


-- ==================================================================================================
-- TASK 4: Create a view sales_clean that removes the duplicate return rows and adds Line Total (USD) 
-- ==================================================================================================
-- CHECKING TRANSACTION TYPES
SELECT
    transaction_type,
    COUNT(*) AS Total_Records
FROM transactions
GROUP BY transaction_type;

-- CHECKING DUPLICATE RETURN RECORDS
SELECT
    invoice_id,
    product_id,
    COUNT(*) AS Duplicate_Count
FROM transactions
WHERE transaction_type = 'Return'
GROUP BY invoice_id, product_id
HAVING COUNT(*) > 1
LIMIT 20;

-- INSPECTING DUPLICATE RETURN RECORDS
SELECT *
FROM transactions
WHERE transaction_type = 'Return'
  AND invoice_id = 'RET-CN-006-02865290'
  AND product_id = 173;

-- IDENTIFYING EXACT DUPLICATE RETURNS
SELECT
    invoice_id,
    product_id,
    transaction_date,
    quantity,
    line_total,
    COUNT(*) AS Duplicate_Count
FROM transactions
WHERE transaction_type = 'Return'
GROUP BY
    invoice_id,
    product_id,
    transaction_date,
    quantity,
    line_total
HAVING COUNT(*) > 1
LIMIT 20;

--  VERIFYING EXACT DUPLICATE RETURN RECORDS
SELECT *
FROM transactions
WHERE transaction_type = 'Return'
  AND invoice_id = 'RET-CN-006-02871859'
  AND product_id = 1033;

--  COUNT EXACT DUPLICATE TRANSACTION ROWS
SELECT
    COUNT(*) - COUNT(DISTINCT CONCAT_WS('|',
        invoice_id,
        line,
        customer_id,
        product_id,
        size,
        color,
        unit_price,
        quantity,
        transaction_date,
        discount,
        line_total,
        store_id,
        employee_id,
        currency,
        currency_symbol,
        sku,
        transaction_type,
        payment_method,
        invoice_total
    )) AS Duplicate_Rows
FROM transactions;

-- ## CREATING SALES_CLEAN VIEW  ##
CREATE OR REPLACE VIEW sales_clean AS
SELECT DISTINCT
   transactions.*,
   transactions.line_total * exchange_rates .usd_rate AS line_total_usd
FROM transactions 
JOIN exchange_rates 
    ON transactions.currency = exchange_rates .currency;

-- -- Checking cleaned transaction record count
SELECT COUNT(*) AS Clean_Transactions
FROM sales_clean;

-- VERIFYING SALES_CLEAN VIEW
SELECT *
FROM sales_clean
LIMIT 10;


-- =================================================
--  TASK 5: CREATING  INDEXES  
-- =================================================
-- INDEX ON CUSTOMER ID
CREATE INDEX idx_customer_id
ON transactions (customer_id);

-- INDEX ON PRODUCT ID
CREATE INDEX idx_product_id
ON transactions (product_id);

-- INDEX ON STORE ID
CREATE INDEX idx_store_id
ON transactions (store_id);

-- INDEX ON TRANSACTION DATE
CREATE INDEX idx_transaction_date
ON transactions (transaction_date);




-- =================================================
-- Question 1: Store and Country Performance
-- =================================================
### A. STORE WISE PERFORMANCE ###
-- 1. Combined Store-Wise Performance Sale Transactions Only
SELECT
    stores.`Country`,
    stores.`Store Name`,
    SUM(sales_clean.quantity) AS Units_Sold,
    COUNT(DISTINCT sales_clean.invoice_id) AS Unique_Sale_Invoices,
    ROUND(
        SUM(sales_clean.line_total_usd)
        / COUNT(DISTINCT sales_clean.invoice_id),
        2
    ) AS Average_Basket_Value,
    ROUND(
        SUM(sales_clean.line_total_usd), 2
    ) AS Gross_Sales,
    ROUND(
        SUM(products.`Production Cost` * sales_clean.quantity),
        2
    ) AS Cost_Of_Goods_Sold,
    ROUND(
        (
            SUM(sales_clean.line_total_usd)
            - SUM(products.`Production Cost` * sales_clean.quantity)
        )
        / NULLIF(SUM(sales_clean.line_total_usd), 0) * 100,
        2
    ) AS Gross_Margin_Percentage
FROM sales_clean
JOIN stores
    ON sales_clean.store_id = stores.`Store ID`
JOIN products
    ON sales_clean.product_id = products.`Product ID`
WHERE sales_clean.transaction_type = "Sale"
GROUP BY
    stores.`Country`,
    stores.`Store Name`
ORDER BY Gross_Sales DESC;

 
-- 2. Net Sales by Store = Sale Amount + Return Amount
SELECT
    stores.`Country`,
    stores.`Store Name`,
    ROUND(SUM(sales_clean.line_total_usd), 2) AS Net_Sales
FROM sales_clean
JOIN stores
    ON sales_clean.store_id = stores.`Store ID`
WHERE sales_clean.transaction_type IN ("Sale", "Return")
GROUP BY
    stores.`Country`,
    stores.`Store Name`
ORDER BY Net_Sales DESC;


-- ## B. COUNTRY WISE PERFORMANCE ##
SELECT
	stores.`Country`,
    --  Net Sales
    SUM(sales_clean.line_total_usd) AS Net_Sales,

    --  Units Sold
    SUM(sales_clean.quantity) AS Units_Sold,

    -- Count Unique Sale Invoices
    COUNT(DISTINCT sales_clean.invoice_id) AS Unique_Sale_Invoices,

    --  Average Basket Value
    SUM(sales_clean.line_total_usd) /
    COUNT(DISTINCT sales_clean.invoice_id) AS Average_Basket_Value,

    -- Gross Sales
    SUM(sales_clean.line_total_usd) AS Gross_Sales,

    -- Cost of Goods Sold
    SUM(products.`Production Cost` * sales_clean.quantity) AS COGS,

    -- Gross Margin Percentage
    (
        SUM(sales_clean.line_total_usd)
        - SUM(products.`Production Cost` * sales_clean.quantity)
    )
    / SUM(sales_clean.line_total_usd) * 100
    AS Gross_Margin_Percentage
FROM sales_clean
JOIN stores
    ON sales_clean.store_id = stores.`Store ID`
JOIN products
    ON sales_clean.product_id = products.`Product ID`
WHERE sales_clean.transaction_type = 'Sale'
GROUP BY
    stores.`Country`
ORDER BY
    Net_Sales DESC;
    
    

-- =================================================
--  Question 2: Sales Trend and Seasonality 
-- =================================================
--  A. MONTHLY NET SALES AND YOY GROWTH

-- Calculating Monthly Net Sales
WITH Monthly_Sales AS
(
	SELECT
        YEAR(sales_clean.transaction_date) AS Sales_Year,
        MONTH(sales_clean.transaction_date) AS Sales_Month,
        SUM(sales_clean.line_total_usd) AS Net_Sales
    FROM sales_clean
    WHERE sales_clean.transaction_type IN ('Sale', 'Return')
    AND sales_clean.transaction_date >= '2023-01-01'
    AND sales_clean.transaction_date < '2025-01-01'
    GROUP BY
        YEAR(sales_clean.transaction_date),
        MONTH(sales_clean.transaction_date)
)
-- Comparing Monthly Sales with Previous Year's  monthly Sales
SELECT
    Sales_Year,
    Sales_Month,
    Net_Sales,
    LAG(Net_Sales, 1) OVER (
        PARTITION BY Sales_Month
        ORDER BY Sales_Year
    ) AS Previous_Year_Sales,
    
    --  Year-over-Year Growth Percentage
    round((
        (Net_Sales - LAG(Net_Sales, 1) OVER (
            PARTITION BY Sales_Month
            ORDER BY Sales_Year
        ))
        /
        NULLIF(
            LAG(Net_Sales, 1) OVER (
                PARTITION BY Sales_Month
                ORDER BY Sales_Year
            ), 0
        )
    ) * 100,2)  AS YoY_Growth_Percentage
FROM Monthly_Sales
ORDER BY
    Sales_Year,
    Sales_Month;


-- B. TOP 3 PEAK SALES MONTHS
--  Monthly Net Sales
WITH Monthly_Sales AS
(
    SELECT
        YEAR(sales_clean.transaction_date) AS Sales_Year,
        MONTH(sales_clean.transaction_date) AS Sales_Month,
        SUM(sales_clean.line_total_usd) AS Net_Sales
    FROM sales_clean
    WHERE sales_clean.transaction_type IN ("Sale", "Return")
    AND sales_clean.transaction_date >= "2023-01-01"
    AND sales_clean.transaction_date < "2025-01-01"
    GROUP BY
        YEAR(sales_clean.transaction_date),
        MONTH(sales_clean.transaction_date)
),
-- Rank Months Based on Net Sales
Ranked_Months AS
(
    SELECT
        Sales_Year,
        Sales_Month,
        Net_Sales,
        RANK() OVER (
            ORDER BY Net_Sales DESC
        ) AS Sales_Rank
    FROM Monthly_Sales
)
--  Top 3 Peak Sales Months 
SELECT *
FROM Ranked_Months
WHERE Sales_Rank <= 3
ORDER BY Sales_Rank;


-- C. THE WEAKEST SALES MONTH
-- Monthly Net Sales
WITH Monthly_Sales AS
(
    SELECT
        YEAR(sales_clean.transaction_date) AS Sales_Year,
        MONTH(sales_clean.transaction_date) AS Sales_Month,
        SUM(sales_clean.line_total_usd) AS Net_Sales
    FROM sales_clean
    WHERE sales_clean.transaction_type IN ("Sale", "Return")
    AND sales_clean.transaction_date >= "2023-01-01"
    AND sales_clean.transaction_date < "2025-01-01"

    GROUP BY
        YEAR(sales_clean.transaction_date),
        MONTH(sales_clean.transaction_date)
),
-- Rank Months from Lowest to Highest Net Sales
Ranked_Months AS
(
    SELECT
        Sales_Year,
        Sales_Month,
        Net_Sales,
        RANK() OVER (
            ORDER BY Net_Sales ASC
        ) AS Sales_Rank
	FROM Monthly_Sales
)
--  The Weakest Sales Month
SELECT *
FROM Ranked_Months
WHERE Sales_Rank = 1;


-- D. DECEMBER DISCOUNTED SHARE
SELECT
    COUNT(*) AS Total_Sale_Lines,
    --  Discounted Sale Lines
    SUM(
        CASE
            WHEN sales_clean.discount > 0 THEN 1
            ELSE 0
        END
    ) AS Discounted_Sale_Lines,
    --  Discounted Share Percentage
    ROUND(
        SUM(
            CASE
                WHEN sales_clean.discount > 0 THEN 1
                ELSE 0
            END
        ) * 100.0 / COUNT(*),2
    ) AS Discounted_Share_Percentage
FROM sales_clean
WHERE sales_clean.transaction_type = "Sale"
AND MONTH(sales_clean.transaction_date) = 12
AND YEAR(sales_clean.transaction_date) IN (2023, 2024);





-- =================================================
-- Question 3: Discount Depth and Gross Margin
-- =================================================
-- A. SALES AND MARGIN BY DISCOUNT LEVEL

SELECT
    sales_clean.discount AS Discount_Level,
    COUNT(*) AS Total_Sale_Lines,
    SUM(sales_clean.quantity) AS Units_Sold,
    SUM(sales_clean.line_total_usd) AS Gross_Sales,
    ROUND(
        (
            SUM(sales_clean.line_total_usd)
            - SUM(products.`Production Cost` * sales_clean.quantity)
        )
        / NULLIF(SUM(sales_clean.line_total_usd), 0) * 100,
        2
    ) AS Gross_Margin_Percentage
FROM sales_clean
JOIN products
    ON sales_clean.product_id = products.`Product ID`
WHERE sales_clean.transaction_type = "Sale"
GROUP BY sales_clean.discount
ORDER BY sales_clean.discount;

-- B. MARGIN GIVEN UP AT EACH DISCOUNT LEVEL
WITH Discount_Margin AS
(
	SELECT
        sales_clean.discount AS Discount_Level,
        ROUND(
            (
                SUM(sales_clean.line_total_usd)
                - SUM(products.`Production Cost` * sales_clean.quantity)
            )
            / NULLIF(SUM(sales_clean.line_total_usd), 0) * 100,
            2
        ) AS Gross_Margin_Percentage
    FROM sales_clean
    JOIN products
        ON sales_clean.product_id = products.`Product ID`
    WHERE sales_clean.transaction_type = "Sale"
    GROUP BY
        sales_clean.discount
),
--  Previous Discount Level's Margin
Previous_Margin AS
(
    SELECT
        Discount_Level,
        Gross_Margin_Percentage,

        LAG(Gross_Margin_Percentage) OVER (
            ORDER BY Discount_Level
        ) AS Previous_Margin
    FROM Discount_Margin
)
--  Margin Given Up
SELECT
    Discount_Level,
    Gross_Margin_Percentage,
    Previous_Margin,
    ROUND(
        Previous_Margin - Gross_Margin_Percentage,
        2
    ) AS Margin_Given_Up
FROM Previous_Margin
ORDER BY
    Discount_Level;






-- =================================================
-- BUSINESS QUESTION 4: CAMPAIGN PERFORMANCE
-- =================================================
-- A. CHECKING CAMPAIGN DATES AND YEAR-WISE COUNT
SELECT
    YEAR(discounts.Start) AS Campaign_Year,
    MIN(discounts.Start) AS First_Campaign_Date,
    MAX(discounts.End) AS Last_Campaign_Date,
    COUNT(*) AS Total_Campaign_Records
FROM discounts
GROUP BY
    YEAR(discounts.Start)
ORDER BY
    Campaign_Year;


-- B. CAMPAIGN PERFORMANCE
SELECT
    discounts.Description AS Campaign_Name,
    discounts.Discont AS Campaign_Discount,
    SUM(sales_clean.quantity) AS Units_Sold,
    SUM(sales_clean.line_total_usd) AS Gross_Sales,
    SUM(products.`Production Cost` * sales_clean.quantity) AS COGS,
    ROUND(
        (
            SUM(sales_clean.line_total_usd)
            - SUM(products.`Production Cost` * sales_clean.quantity)
        )
        / NULLIF(SUM(sales_clean.line_total_usd), 0) * 100,
        2
    ) AS Gross_Margin_Percentage
FROM sales_clean
JOIN products
    ON sales_clean.product_id = products.`Product ID`
JOIN discounts
    ON sales_clean.transaction_date BETWEEN discounts.Start AND discounts.End
    AND products.Category = discounts.Category
    AND products.`Sub Category` = discounts.`Sub Category`
WHERE sales_clean.transaction_type = "Sale"
AND YEAR(discounts.Start) IN (2023, 2024)
GROUP BY
    discounts.Description,
    discounts.Discont
ORDER BY
    Gross_Sales DESC;



-- C. CAMPAIGN VS PRE-CAMPAIGN PERFORMANCE
SELECT 
    discounts.Description AS Campaign_Name,
    discounts.Start AS Campaign_Start_Date,
    discounts.End AS Campaign_End_Date,
    SUM(CASE
        WHEN
            sales_clean.transaction_date >= discounts.Start
                AND sales_clean.transaction_date < DATE_ADD(discounts.End, INTERVAL 1 DAY)
        THEN
            sales_clean.quantity
        ELSE 0
    END) AS Campaign_Units_Sold,
    SUM(CASE
        WHEN
            sales_clean.transaction_date >= discounts.Start
                AND sales_clean.transaction_date < DATE_ADD(discounts.End, INTERVAL 1 DAY)
        THEN
            sales_clean.line_total_usd
        ELSE 0
    END) AS Campaign_Gross_Sales,
    SUM(CASE
        WHEN
            sales_clean.transaction_date >= discounts.Start
                AND sales_clean.transaction_date < DATE_ADD(discounts.End, INTERVAL 1 DAY)
        THEN
            products.`Production Cost` * sales_clean.quantity
        ELSE 0
    END) AS Campaign_COGS,
    ROUND((SUM(CASE
                WHEN
                    sales_clean.transaction_date >= discounts.Start
                        AND sales_clean.transaction_date < DATE_ADD(discounts.End, INTERVAL 1 DAY)
                THEN
                    sales_clean.line_total_usd
                ELSE 0
            END) - SUM(CASE
                WHEN
                    sales_clean.transaction_date >= discounts.Start
                        AND sales_clean.transaction_date < DATE_ADD(discounts.End, INTERVAL 1 DAY)
                THEN
                    products.`Production Cost` * sales_clean.quantity
                ELSE 0
            END)) / NULLIF(SUM(CASE
                        WHEN
                            sales_clean.transaction_date >= discounts.Start
                                AND sales_clean.transaction_date < DATE_ADD(discounts.End, INTERVAL 1 DAY)
                        THEN
                            sales_clean.line_total_usd
                        ELSE 0
                    END),
                    0) * 100,
            2) AS Campaign_Gross_Margin_Percentage,
    SUM(CASE
        WHEN
            sales_clean.transaction_date >= DATE_SUB(discounts.Start,
                INTERVAL DATEDIFF(discounts.End, discounts.Start) + 1 DAY)
                AND sales_clean.transaction_date < discounts.Start
        THEN
            sales_clean.line_total_usd
        ELSE 0
    END) AS Pre_Campaign_Gross_Sales
FROM
    sales_clean
        JOIN
    products ON sales_clean.product_id = products.`Product ID`
        JOIN
    discounts ON ((discounts.Category IS NULL
        AND discounts.`Sub Category` IS NULL)
        OR (products.Category = discounts.Category
        AND products.`Sub Category` = discounts.`Sub Category`))
WHERE
    sales_clean.transaction_type = 'Sale'
        AND discounts.Start >= '2023-01-01'
        AND discounts.Start < '2025-01-01'
        AND sales_clean.transaction_date >= DATE_SUB(discounts.Start,
        INTERVAL DATEDIFF(discounts.End, discounts.Start) + 1 DAY)
        AND sales_clean.transaction_date < DATE_ADD(discounts.End, INTERVAL 1 DAY)
GROUP BY discounts.Description , discounts.Start , discounts.End
ORDER BY discounts.Start;




-- =================================================
-- Question 5: Category and Product Performance
-- =================================================
-- A. CATEGORY AND SUBCATEGORY PERFORMANCE

SELECT 
    products.Category,
    products.`Sub Category`,
    SUM(sales_clean.line_total_usd) AS Net_Sales,
    SUM(CASE
        WHEN sales_clean.transaction_type = 'Sale' THEN sales_clean.quantity
        ELSE 0
    END) AS Units_Sold,
    SUM(CASE
        WHEN sales_clean.transaction_type = 'Sale' THEN sales_clean.line_total_usd
        ELSE 0
    END) AS Gross_Sales,
    SUM(CASE
        WHEN sales_clean.transaction_type = 'Sale' THEN products.`Production Cost` * sales_clean.quantity
        ELSE 0
    END) AS COGS,
    ROUND((SUM(CASE
                WHEN sales_clean.transaction_type = 'Sale' THEN sales_clean.line_total_usd
                ELSE 0
            END) - SUM(CASE
                WHEN sales_clean.transaction_type = 'Sale' THEN products.`Production Cost` * sales_clean.quantity
                ELSE 0
            END)) / NULLIF(SUM(CASE
                        WHEN sales_clean.transaction_type = 'Sale' THEN sales_clean.line_total_usd
                        ELSE 0
                    END),
                    0) * 100,
            2) AS Gross_Margin_Percentage
FROM
    sales_clean
        JOIN
    products ON sales_clean.product_id = products.`Product ID`
WHERE
    sales_clean.transaction_type IN ('Sale' , 'Return')
GROUP BY products.Category , products.`Sub Category`
ORDER BY Net_Sales DESC;

SELECT COUNT(*)
FROM sales_clean;



-- B. TOP 5 PRODUCTS IN EACH CATEGORY
-- sales performance for each product
WITH Product_Performance AS
(
    SELECT
        products.Category,
        products.`Product ID`,
        products.`Description EN`,
        SUM(sales_clean.line_total_usd) AS Net_Sales,
        SUM(
            CASE
                WHEN sales_clean.transaction_type = "Sale"
                THEN sales_clean.quantity
                ELSE 0
            END
        ) AS Units_Sold
    FROM sales_clean
    JOIN products
        ON sales_clean.product_id = products.`Product ID`
    WHERE sales_clean.transaction_type IN ("Sale", "Return")
    GROUP BY
        products.Category,
        products.`Product ID`,
        products.`Description EN`
),
-- Rank products within each category
Ranked_Products AS
(
    SELECT
        Product_Performance.*,
        ROW_NUMBER() OVER (
            PARTITION BY Category
            ORDER BY Net_Sales DESC
        ) AS Product_Rank
    FROM Product_Performance
)
-- The top 5 products from each category
SELECT *
FROM Ranked_Products
WHERE Product_Rank <= 5
ORDER BY
    Category,
    Product_Rank;



-- C.  NET SALES CONTRIBUTION PERCENTAGE
WITH Category_Performance AS
(
    SELECT
        products.Category,
        products.`Sub Category`,
        SUM(sales_clean.line_total_usd) AS Net_Sales
    FROM sales_clean
    JOIN products
        ON sales_clean.product_id = products.`Product ID`
    WHERE sales_clean.transaction_type IN ("Sale", "Return")
    GROUP BY
        products.Category,
        products.`Sub Category`
)
SELECT
    Category,
    `Sub Category`,
    Net_Sales,
    ROUND(
        Net_Sales / NULLIF(SUM(Net_Sales) OVER (), 0) * 100,
        2
    ) AS Sales_Contribution_Percentage
FROM Category_Performance
ORDER BY Net_Sales DESC;



-- =================================================
-- Question 6: Return Analysis
-- =================================================

-- A. RETURN RATE BY CATEGORY, SUBCATEGORY AND COUNTRY
WITH Sales AS
(
    SELECT
        invoice_id,
        product_id,
        store_id,
        SUM(quantity) AS Units_Sold,
        SUM(line_total_usd) AS Gross_Sales
    FROM sales_clean
    WHERE transaction_type = 'Sale'
    GROUP BY invoice_id, product_id, store_id
),
Returns AS
(
    SELECT
        REPLACE(invoice_id, 'RET-', 'INV-') AS Original_Invoice_ID,
        product_id,
        store_id,
        SUM(quantity) AS Units_Returned,
        SUM(ABS(line_total_usd)) AS Returned_Value
    FROM sales_clean
    WHERE transaction_type = 'Return'
    GROUP BY invoice_id, product_id, store_id
)
SELECT
    p.Category,
    p.`Sub Category`,
    st.Country,
    SUM(s.Units_Sold) AS Units_Sold,
    SUM(COALESCE(r.Units_Returned, 0)) AS Units_Returned,
    ROUND(
        SUM(COALESCE(r.Units_Returned, 0))
        / NULLIF(SUM(s.Units_Sold), 0) * 100, 2
    ) AS Unit_Return_Rate,
    ROUND(SUM(s.Gross_Sales), 2) AS Gross_Sales,
    ROUND(SUM(COALESCE(r.Returned_Value, 0)), 2) AS Returned_Value,
    ROUND(
        SUM(COALESCE(r.Returned_Value, 0))
        / NULLIF(SUM(s.Gross_Sales), 0) * 100, 2
    ) AS Value_Return_Rate
FROM Sales s
JOIN products p
    ON s.product_id = p.`Product ID`
JOIN stores st
    ON s.store_id = st.`Store ID`
LEFT JOIN Returns r
    ON s.invoice_id = r.Original_Invoice_ID
    AND s.product_id = r.product_id
    AND s.store_id = r.store_id
GROUP BY
    p.Category,
    p.`Sub Category`,
    st.Country
ORDER BY Unit_Return_Rate DESC;



-- B. RETURN RATE BY ORIGINAL SALE DISCOUNT
-- original sale information
WITH Original_Sales AS
(
    SELECT
        invoice_id,
        product_id,
        discount,
        SUM(quantity) AS Units_Sold
    FROM sales_clean
    WHERE transaction_type = 'Sale'
    GROUP BY
        invoice_id,
        product_id,
        discount
),
Returned_Products AS
(
    SELECT
        invoice_id,
        REPLACE(invoice_id, 'RET-', 'INV-') AS Original_Invoice_ID,
        product_id,
        SUM(quantity) AS Units_Returned
    FROM sales_clean
    WHERE transaction_type = 'Return'
    GROUP BY
        invoice_id,
        product_id
),
Valid_Returns AS
(
    SELECT
        s.discount,
        s.Units_Sold,
        r.Units_Returned
    FROM Original_Sales s
    JOIN Returned_Products r
        ON s.invoice_id = r.Original_Invoice_ID
        AND s.product_id = r.product_id
)
SELECT
    discount AS Original_Sale_Discount,
    SUM(Units_Sold) AS Units_Sold,
    SUM(Units_Returned) AS Units_Returned,
    ROUND(
        SUM(Units_Returned)
        / NULLIF(SUM(Units_Sold), 0) * 100,
        2
    ) AS Return_Rate_Percentage
FROM Valid_Returns
GROUP BY discount
ORDER BY discount;



-- C. AVERAGE DAYS TAKEN TO RETURN PRODUCTS
WITH Original_Sales AS
(
    SELECT
        invoice_id,
        product_id,
        transaction_date AS Sale_Date
    FROM sales_clean
    WHERE transaction_type = "Sale"
),
Returned_Products AS
(
    SELECT
        invoice_id,
        REPLACE(invoice_id, "RET-", "INV-") AS Original_Invoice_ID,
        product_id,
        transaction_date AS Return_Date
    FROM sales_clean
    WHERE transaction_type = "Return"
),
Valid_Returns AS
(
    SELECT
        Returned_Products.invoice_id,
        Returned_Products.product_id,
        Original_Sales.Sale_Date,
        Returned_Products.Return_Date
    FROM Returned_Products
    JOIN Original_Sales
        ON Returned_Products.Original_Invoice_ID = Original_Sales.invoice_id
        AND Returned_Products.product_id = Original_Sales.product_id
    WHERE Returned_Products.Return_Date >= Original_Sales.Sale_Date
)
SELECT
    ROUND(
        AVG(DATEDIFF(Return_Date, Sale_Date)), 2
    ) AS Average_Days_To_Return
FROM Valid_Returns;


-- D. DISCOUNTED VS NON-DISCOUNTED RETURN RATE
-- Comparing Return Rates between Discounted and Full-Price Products
WITH Original_Sales AS
(
    SELECT
        invoice_id,
        product_id,
        discount,
        SUM(quantity) AS Units_Sold
    FROM sales_clean
    WHERE transaction_type = "Sale"
    GROUP BY
        invoice_id,
        product_id,
        discount
),
Returned_Products AS
(
    SELECT
        REPLACE(invoice_id, "RET-", "INV-") AS Original_Invoice_ID,
        product_id,
        SUM(quantity) AS Units_Returned
    FROM sales_clean
    WHERE transaction_type = "Return"
    GROUP BY
        invoice_id,
        product_id
)
SELECT
    CASE
        WHEN Original_Sales.discount = 0
        THEN "Full Price"
        ELSE "Discounted"
    END AS Purchase_Type,
    SUM(Original_Sales.Units_Sold) AS Total_Units_Sold,
    SUM(COALESCE(Returned_Products.Units_Returned, 0)) AS Total_Units_Returned,
    ROUND(
        SUM(COALESCE(Returned_Products.Units_Returned, 0))
        / NULLIF(SUM(Original_Sales.Units_Sold), 0) * 100,
        2
    ) AS Return_Rate_Percentage
FROM Original_Sales
LEFT JOIN Returned_Products
    ON Original_Sales.invoice_id = Returned_Products.Original_Invoice_ID
    AND Original_Sales.product_id = Returned_Products.product_id
GROUP BY
    CASE
        WHEN Original_Sales.discount = 0
        THEN "Full Price"
        ELSE "Discounted"
    END;






-- =================================================
-- Question 7: Customer Purchase Behaviour
-- =================================================
-- A. Analysing customer activity by country and gender
WITH Customer_Purchases AS
(
    SELECT
        sales_clean.customer_id,
        customers.Country,
        customers.Gender,
        COUNT(DISTINCT sales_clean.invoice_id) AS Total_Invoices,
        SUM(sales_clean.line_total_usd) AS Total_Spend
    FROM sales_clean
    JOIN customers
        ON sales_clean.customer_id = customers.`Customer ID`
    WHERE sales_clean.transaction_type = "Sale"
    GROUP BY
        sales_clean.customer_id,
        customers.Country,
        customers.Gender
)
SELECT
    Country,
    Gender,
    COUNT(*) AS Active_Customers,
    SUM(
        CASE
            WHEN Total_Invoices > 1 THEN 1
            ELSE 0
        END
    ) AS Repeat_Customers,
    ROUND(
        SUM(
            CASE
                WHEN Total_Invoices > 1 THEN 1
                ELSE 0
            END
        ) / COUNT(*) * 100,
        2
    ) AS Repeat_Rate_Percentage,
    ROUND(AVG(Total_Invoices), 2) AS Average_Sale_Invoices,
    ROUND(AVG(Total_Spend), 2) AS Average_Spend_Per_Customer
FROM Customer_Purchases
GROUP BY
    Country,
    Gender
ORDER BY
    Country,
    Gender;


-- B. Identify registered customers who have never made a purchase
SELECT
    COUNT(*) AS Customers_Never_Purchased
FROM customers
WHERE customers.`Customer ID` NOT IN
(
    SELECT DISTINCT
        sales_clean.customer_id
    FROM sales_clean
    WHERE sales_clean.transaction_type = "Sale"
);




-- =================================================
-- Question 8: RFM Customer Segmentation
-- =================================================
-- Business Question 8: RFM Customer Segmentation
-- A. Calculate Recency, Frequency and Monetary for each customer
WITH Sales_Summary AS
(
    SELECT
        customer_id,
        COUNT(DISTINCT invoice_id) AS Purchase_Frequency,
        MAX(transaction_date) AS Last_Purchase_Date
    FROM sales_clean
    WHERE transaction_type = "Sale"
    GROUP BY customer_id
),
Net_Spend AS
(
    SELECT
        customer_id,
        SUM(line_total_usd) AS Monetary_Value
    FROM sales_clean
    GROUP BY customer_id
),
Analysis_Date AS
(
    SELECT
        DATE_ADD(MAX(transaction_date), INTERVAL 1 DAY) AS Reference_Date
    FROM sales_clean
)
SELECT
    Sales_Summary.customer_id,
    DATEDIFF(
        Analysis_Date.Reference_Date,
        Sales_Summary.Last_Purchase_Date
    ) AS Recency,
    Sales_Summary.Purchase_Frequency AS Frequency,
    ROUND(Net_Spend.Monetary_Value, 2) AS Monetary
FROM Sales_Summary
JOIN Net_Spend
    ON Sales_Summary.customer_id = Net_Spend.customer_id
CROSS JOIN Analysis_Date 
ORDER BY Monetary DESC;


-- B. Assign RFM Scores Using NTILE(5) to divide customers into five groups
WITH Sales_Summary AS
(
    SELECT
        customer_id,
        COUNT(DISTINCT invoice_id) AS Purchase_Frequency,
        MAX(transaction_date) AS Last_Purchase_Date
    FROM sales_clean
    WHERE transaction_type = "Sale"
    GROUP BY customer_id
),
Net_Spend AS
(
    SELECT
        customer_id,
        SUM(line_total_usd) AS Monetary_Value
    FROM sales_clean
    GROUP BY customer_id
),
Analysis_Date AS
(
    SELECT
        DATE_ADD(MAX(transaction_date), INTERVAL 1 DAY) AS Reference_Date
    FROM sales_clean
),
RFM_Calculation AS
(
    SELECT
        Sales_Summary.customer_id,
        DATEDIFF(
            Analysis_Date.Reference_Date,
            Sales_Summary.Last_Purchase_Date
        ) AS Recency,
        Sales_Summary.Purchase_Frequency AS Frequency,
        Net_Spend.Monetary_Value AS Monetary
    FROM Sales_Summary
    JOIN Net_Spend
        ON Sales_Summary.customer_id = Net_Spend.customer_id
    CROSS JOIN Analysis_Date
)
SELECT
    customer_id,
    Recency,
    Frequency,
    ROUND(Monetary, 2) AS Monetary,
    NTILE(5) OVER (ORDER BY Recency DESC) AS R_Score,
    NTILE(5) OVER (ORDER BY Frequency ASC) AS F_Score,
    NTILE(5) OVER (ORDER BY Monetary ASC) AS M_Score
FROM RFM_Calculation;



-- C. Create RFM Customer Segments Classify customers based on their RFM scores
WITH Sales_Summary AS
(
    SELECT
        customer_id,
        COUNT(DISTINCT invoice_id) AS Frequency,
        MAX(transaction_date) AS Last_Purchase_Date
    FROM sales_clean
    WHERE transaction_type = "Sale"
    GROUP BY customer_id
),
Net_Spend AS
(
    SELECT
        customer_id,
        SUM(line_total_usd) AS Monetary
    FROM sales_clean
    GROUP BY customer_id
),
Analysis_Date AS
(
    SELECT
        DATE_ADD(MAX(transaction_date), INTERVAL 1 DAY) AS Reference_Date
    FROM sales_clean
),
RFM_Calculation AS
(
    SELECT
        Sales_Summary.customer_id,

        DATEDIFF(
            Analysis_Date.Reference_Date,
            Sales_Summary.Last_Purchase_Date
        ) AS Recency,
        Sales_Summary.Frequency,
        Net_Spend.Monetary
    FROM Sales_Summary
    JOIN Net_Spend
        ON Sales_Summary.customer_id = Net_Spend.customer_id
    CROSS JOIN Analysis_Date
),
RFM_Scores AS
(
    SELECT
        customer_id,
        Recency,
        Frequency,
        Monetary,
        NTILE(5) OVER (ORDER BY Recency DESC) AS R_Score,
        NTILE(5) OVER (ORDER BY Frequency ASC) AS F_Score,
        NTILE(5) OVER (ORDER BY Monetary ASC) AS M_Score

    FROM RFM_Calculation
),
Customer_Segments AS
(
    SELECT
        customer_id,
        Recency,
        Frequency,
        Monetary,
        R_Score,
        F_Score,
        M_Score,
        CASE
            WHEN R_Score >= 4 AND F_Score >= 4 AND M_Score >= 4
                THEN "Champions"

            WHEN R_Score >= 3 AND F_Score >= 4
                THEN "Loyal Customers"

            WHEN R_Score >= 4 AND F_Score <= 2
                THEN "Potential Loyalists"

            WHEN R_Score <= 2 AND F_Score >= 3
                THEN "At Risk"

            WHEN R_Score = 1 AND F_Score = 1
                THEN "Hibernating"

            ELSE "Others"
        END AS Customer_Segment
    FROM RFM_Scores
)
SELECT *
FROM Customer_Segments;



-- =================================================
-- Question 9: Cohort Retention Analysis
-- =================================================
-- A. Finding each customer's first purchase quarter
WITH First_Purchase AS
(
    SELECT
        customer_id,
        MIN(transaction_date) AS First_Purchase_Date
    FROM sales_clean
    WHERE transaction_type = "Sale"
    GROUP BY customer_id
)
SELECT
    customer_id,
    First_Purchase_Date,
    YEAR(First_Purchase_Date) AS Cohort_Year,
    QUARTER(First_Purchase_Date) AS Cohort_Quarter
FROM First_Purchase
ORDER BY First_Purchase_Date;



-- B. Identifying customer purchase quarters
SELECT DISTINCT
    customer_id,
    YEAR(transaction_date) AS Purchase_Year,
    QUARTER(transaction_date) AS Purchase_Quarter
FROM sales_clean
WHERE transaction_type = "Sale"
ORDER BY customer_id, Purchase_Year, Purchase_Quarter;



-- C. Calculating customer retention by cohort quarter
WITH First_Purchase AS
(
    SELECT
        customer_id,
        MIN(transaction_date) AS First_Purchase_Date
    FROM sales_clean
    WHERE transaction_type = "Sale"
    GROUP BY customer_id
),
Customer_Cohort AS
(
    SELECT
        customer_id,
        YEAR(First_Purchase_Date) AS Cohort_Year,
        QUARTER(First_Purchase_Date) AS Cohort_Quarter
    FROM First_Purchase
),
Purchase_Quarter AS
(
    SELECT DISTINCT
        customer_id,
        YEAR(transaction_date) AS Purchase_Year,
        QUARTER(transaction_date) AS Purchase_Quarter
    FROM sales_clean
    WHERE transaction_type = "Sale"
),
Cohort_Activity AS
(
    SELECT
        Customer_Cohort.Cohort_Year,
        Customer_Cohort.Cohort_Quarter,
        Purchase_Quarter.Purchase_Year,
        Purchase_Quarter.Purchase_Quarter,
        COUNT(DISTINCT Customer_Cohort.customer_id) AS Active_Customers
    FROM Customer_Cohort
    JOIN Purchase_Quarter
        ON Customer_Cohort.customer_id = Purchase_Quarter.customer_id
    GROUP BY
        Customer_Cohort.Cohort_Year,
        Customer_Cohort.Cohort_Quarter,
        Purchase_Quarter.Purchase_Year,
        Purchase_Quarter.Purchase_Quarter
)
SELECT
    Cohort_Year,
    Cohort_Quarter,
    Purchase_Year,
    Purchase_Quarter,
    Active_Customers
FROM Cohort_Activity
ORDER BY
    Cohort_Year,
    Cohort_Quarter,
    Purchase_Year,
    Purchase_Quarter;





-- D.Calculate cohort retention percentage
WITH First_Purchase AS
(
    SELECT
        customer_id,
        MIN(transaction_date) AS First_Purchase_Date
    FROM sales_clean
    WHERE transaction_type = "Sale"
    GROUP BY customer_id
),
Customer_Cohort AS
(
    SELECT
        customer_id,
        YEAR(First_Purchase_Date) AS Cohort_Year,
        QUARTER(First_Purchase_Date) AS Cohort_Quarter
    FROM First_Purchase
),
Cohort_Size AS
(
    SELECT
        Cohort_Year,
        Cohort_Quarter,
        COUNT(*) AS Total_Cohort_Customers
    FROM Customer_Cohort
    GROUP BY Cohort_Year, Cohort_Quarter
),
Purchase_Quarter AS
(
    SELECT DISTINCT
        customer_id,
        YEAR(transaction_date) AS Purchase_Year,
        QUARTER(transaction_date) AS Purchase_Quarter
    FROM sales_clean
    WHERE transaction_type = "Sale"
),
Cohort_Activity AS
(
    SELECT
        Customer_Cohort.Cohort_Year,
        Customer_Cohort.Cohort_Quarter,
        Purchase_Quarter.Purchase_Year,
        Purchase_Quarter.Purchase_Quarter,
        COUNT(DISTINCT Customer_Cohort.customer_id) AS Active_Customers
    FROM Customer_Cohort
    JOIN Purchase_Quarter
        ON Customer_Cohort.customer_id = Purchase_Quarter.customer_id
    GROUP BY
        Customer_Cohort.Cohort_Year,
        Customer_Cohort.Cohort_Quarter,
        Purchase_Quarter.Purchase_Year,
        Purchase_Quarter.Purchase_Quarter
)
SELECT
    Cohort_Activity.Cohort_Year,
    Cohort_Activity.Cohort_Quarter,
    Cohort_Activity.Purchase_Year,
    Cohort_Activity.Purchase_Quarter,
    Cohort_Activity.Active_Customers,
    Cohort_Size.Total_Cohort_Customers,
    ROUND(
        Cohort_Activity.Active_Customers
        / Cohort_Size.Total_Cohort_Customers * 100,
        2
    ) AS Retention_Percentage
FROM Cohort_Activity
JOIN Cohort_Size
    ON Cohort_Activity.Cohort_Year = Cohort_Size.Cohort_Year
    AND Cohort_Activity.Cohort_Quarter = Cohort_Size.Cohort_Quarter
ORDER BY
    Cohort_Activity.Cohort_Year,
    Cohort_Activity.Cohort_Quarter,
    Cohort_Activity.Purchase_Year,
    Cohort_Activity.Purchase_Quarter;



-- ======================================================
-- Question 10: Shopping Patterns and Staff Productivity
-- ======================================================
-- A. Calculate net sales by weekday
SELECT
    DAYNAME(transaction_date) AS Weekday,
    DAYOFWEEK(transaction_date) AS Weekday_Number,
    ROUND(SUM(line_total_usd), 2) AS Net_Sales
FROM sales_clean
GROUP BY
    DAYNAME(transaction_date),
    DAYOFWEEK(transaction_date)
ORDER BY Weekday_Number;


-- B Calculate net sales by hour
SELECT
    HOUR(transaction_date) AS Sales_Hour,
    ROUND(SUM(line_total_usd), 2) AS Net_Sales
FROM sales_clean
GROUP BY HOUR(transaction_date)
ORDER BY Sales_Hour;



-- C. Analysing payment method mix by country
SELECT
    stores.Country,
    sales_clean.payment_method AS Payment_Method,
    COUNT(DISTINCT sales_clean.invoice_id) AS Total_Invoices,
    ROUND(SUM(sales_clean.line_total_usd), 2) AS Net_Sales
FROM sales_clean
JOIN stores
    ON sales_clean.store_id = stores.`Store ID`
WHERE sales_clean.transaction_type = "Sale"
GROUP BY
    stores.Country,
    sales_clean.payment_method
ORDER BY
    stores.Country,
    Total_Invoices DESC;



-- D. Calculate employee sales performance
SELECT
    employees.`Employee ID`,
    employees.Name AS Employee_Name,
    employees.`Store ID`,
    ROUND(SUM(sales_clean.line_total_usd), 2) AS Net_Sales,
    COUNT(DISTINCT sales_clean.invoice_id) AS Total_Invoices,
    ROUND(
        SUM(sales_clean.line_total_usd)
        / NULLIF(COUNT(DISTINCT sales_clean.invoice_id), 0),
        2
    ) AS Average_Basket_Value
FROM sales_clean
JOIN employees
    ON sales_clean.employee_id = employees.`Employee ID`
WHERE sales_clean.transaction_type = "Sale"
GROUP BY
    employees.`Employee ID`,
    employees.Name,
    employees.`Store ID`
ORDER BY Net_Sales DESC;



-- E. Rank employees within each store using DENSE_RANK()
WITH Employee_Performance AS
(
    SELECT
        employees.`Employee ID`,
        employees.Name AS Employee_Name,
        employees.`Store ID`,
        ROUND(SUM(sales_clean.line_total_usd), 2) AS Gross_Sales,
        COUNT(DISTINCT sales_clean.invoice_id) AS Total_Invoices
    FROM sales_clean
    JOIN employees
        ON sales_clean.employee_id = employees.`Employee ID`
    WHERE sales_clean.transaction_type = "Sale"
    GROUP BY
        employees.`Employee ID`,
        employees.Name,
        employees.`Store ID`
)
SELECT
    `Employee ID`,
    Employee_Name,
    `Store ID`,
    Gross_Sales,
    Total_Invoices,
    DENSE_RANK() OVER (
        PARTITION BY `Store ID`
        ORDER BY Gross_Sales DESC
    ) AS Employee_Rank
FROM Employee_Performance
ORDER BY `Store ID`, Employee_Rank;





-- F. Compare employee counts recorded against actual employee records

WITH Actual_Employee_Count AS
(
    SELECT
        `Store ID`,
        COUNT(DISTINCT `Employee ID`) AS Actual_Employees
    FROM employees
    GROUP BY `Store ID`
)
SELECT
    stores.`Store ID`,
    stores.`Store Name`,
    stores.`Number of Employees` AS Recorded_Employees,
    COALESCE(
        Actual_Employee_Count.Actual_Employees,
        0
    ) AS Actual_Employees,
    stores.`Number of Employees`
        - COALESCE(Actual_Employee_Count.Actual_Employees, 0)
        AS Employee_Count_Difference
FROM stores
LEFT JOIN Actual_Employee_Count
    ON stores.`Store ID` = Actual_Employee_Count.`Store ID`
ORDER BY stores.`Store ID`;






























