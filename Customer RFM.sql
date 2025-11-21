
WITH Lastest_Pur as(
			SELECT MAX(OrderDate) Latest FROM dbo.FactInternetSales
			)
,Customer_RFM AS (SELECT s.CustomerKey,c.FirstName+' '+c.LastName CustomerName,
		SUM(s.SalesAmount) Monetary,
		COUNT(s.SalesOrderNumber) Frequency,
		(SELECT * FROM Lastest_Pur) Latest_purchase,


		DATEDIFF(Day,MAX(s.OrderDate),(SELECT * FROM Lastest_Pur)) Recency

 FROM dbo.FactInternetSales s 
JOIN dbo.DimCustomer c
ON s.CustomerKey=c.CustomerKey

GROUP BY s.CustomerKey,c.FirstName+' '+c.LastName),


SCORE_CUST AS (SELECT *,
       NTILE(5) OVER (ORDER BY Recency ASC) AS R_Score,  -- smaller recency → higher score
       NTILE(5) OVER (ORDER BY Frequency DESC) AS F_Score,
       NTILE(5) OVER (ORDER BY Monetary DESC) AS M_Score
FROM Customer_RFM)
SELECT *,
       (R_Score * 100 + F_Score * 10 + M_Score) AS RFM_Score
FROM SCORE_CUST










--chatgpt sol
WITH Latest_Purchase AS (
    SELECT MAX(OrderDate) AS Latest
    FROM dbo.FactInternetSales
),
Customer_RFM AS (
    SELECT 
        s.CustomerKey,
        c.FirstName + ' ' + c.LastName AS CustomerName,
        SUM(s.SalesAmount) AS Monetary,
        COUNT(s.SalesOrderNumber) AS Frequency,
        MAX(s.OrderDate) AS LastPurchaseDate
    FROM dbo.FactInternetSales s
    JOIN dbo.DimCustomer c
        ON s.CustomerKey = c.CustomerKey
    GROUP BY s.CustomerKey, c.FirstName, c.LastName
),
RFM_With_Recency AS (
    SELECT 
        r.*,
        DATEDIFF(DAY, r.LastPurchaseDate, l.Latest) AS Recency
    FROM Customer_RFM r
    CROSS JOIN Latest_Purchase l
),
Scored_Cust AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY Recency ASC) AS R_Score,
           NTILE(5) OVER (ORDER BY Frequency DESC) AS F_Score,
           NTILE(5) OVER (ORDER BY Monetary DESC) AS M_Score
    FROM RFM_With_Recency
)
SELECT *,
       (R_Score * 100 + F_Score * 10 + M_Score) AS RFM_Score
FROM Scored_Cust;


--Chatgpt optimize version
-- 1️⃣ Get latest order date only once



WITH Latest_Purchase AS (
    SELECT MAX(OrderDate) AS Latest
    FROM dbo.FactInternetSales
),

-- 2️⃣ Compute customer-level aggregates
Customer_RFM AS (
    SELECT 
        s.CustomerKey,
        c.FirstName + ' ' + c.LastName AS CustomerName,
        SUM(s.SalesAmount) AS Monetary,
        COUNT(s.SalesOrderNumber) AS Frequency,
        MAX(s.OrderDate) AS LastPurchaseDate
    FROM dbo.FactInternetSales s
    JOIN dbo.DimCustomer c
        ON s.CustomerKey = c.CustomerKey
    GROUP BY s.CustomerKey, c.FirstName, c.LastName
),

-- 3️⃣ Compute Recency by cross joining the single-row latest date
RFM_With_Recency AS (
    SELECT 
        r.*,
        DATEDIFF(DAY, r.LastPurchaseDate, l.Latest) AS Recency
    FROM Customer_RFM r
    CROSS JOIN Latest_Purchase l
),

-- 4️⃣ Compute RFM scores efficiently
SCORE_CUST AS (
    SELECT *,
           NTILE(5) OVER (ORDER BY Recency ASC) AS R_Score,
           NTILE(5) OVER (ORDER BY Frequency DESC) AS F_Score,
           NTILE(5) OVER (ORDER BY Monetary DESC) AS M_Score
    FROM RFM_With_Recency
)

-- 5️⃣ Final selection
SELECT *,
       (R_Score * 100 + F_Score * 10 + M_Score) AS RFM_Score
FROM SCORE_CUST;





CREATE INDEX idx_sales_customer ON FactInternetSales(CustomerKey);
CREATE INDEX idx_sales_orderdate ON FactInternetSales(OrderDate);
