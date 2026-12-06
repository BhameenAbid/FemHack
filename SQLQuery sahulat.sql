

--  Monthly Bookings
   
SELECT
    YEAR(booked_at) AS Booking_Year,
    MONTH(booked_at) AS Booking_Month,
    COUNT(*) AS Total_Bookings
FROM Bookings
GROUP BY
    YEAR(booked_at),
    MONTH(booked_at)
ORDER BY
    Booking_Year,
    Booking_Month;

-- Find the top 10 services by total revenue.

SELECT TOP 10
    s.service_id,
    s.service_name,
    SUM(p.amount_pkr) AS Total_Revenue
FROM Services AS s
INNER JOIN Bookings AS b
    ON s.service_id = b.service_id
INNER JOIN Payments AS p
    ON b.booking_id = p.booking_id
GROUP BY
    s.service_id,
    s.service_name
ORDER BY
    Total_Revenue DESC;


--  Count the total number of bookings for each status.

SELECT
    status,
    COUNT(*) AS Total_Bookings
FROM Bookings
GROUP BY
    status
ORDER BY
    Total_Bookings DESC;


 -- Calculate the total number of unique customers
 
SELECT
    b.area,
    COUNT(DISTINCT b.customer_id) AS Total_Customers,
    SUM (p.amount_pkr) AS Total_Revenue
FROM Bookings AS b
LEFT JOIN Payments AS p
    ON b.booking_id = p.booking_id
GROUP BY
    b.area
ORDER BY
    Total_Revenue DESC;


--Average rating per category (min 50 reviews).

SELECT
    s.category,
    AVG(r.rating) AS Average_Rating
FROM Reviews AS r
INNER JOIN Bookings AS b
    ON r.booking_id = b.booking_id
INNER JOIN Services AS s
    ON b.service_id = s.service_id
GROUP BY s.category
HAVING COUNT(r.review_id) >= 50
ORDER BY Average_Rating DESC;


-- Payment method share with average amount

SELECT
    method AS Payment_Method,
    COUNT(*) AS Total_Payments,
    COUNT(*) * 100.0 / (SELECT COUNT(*) FROM Payments) AS Payment_Share_Percent,
    AVG(amount_pkr) AS Average_Amount
FROM Payments
GROUP BY method
ORDER BY Total_Payments DESC;

-- Average days from booking to scheduled date per area

SELECT
    area,
    AVG(DATEDIFF(DAY, booked_at, scheduled_for)) AS Average_Days
FROM Bookings
GROUP BY area
ORDER BY Average_Days DESC;

-- Top 10 providers by revenue with average rating

WITH ProviderRevenue AS
(
    SELECT
        b.provider_id,
        SUM(p.amount_pkr) AS Total_Revenue
    FROM Bookings AS b
    INNER JOIN Payments AS p
        ON b.booking_id = p.booking_id
    GROUP BY b.provider_id
),
ProviderRating AS
(
    SELECT
        b.provider_id,
        AVG(r.rating) AS Average_Rating
    FROM Bookings AS b
    INNER JOIN Reviews AS r
        ON b.booking_id = r.booking_id
    GROUP BY b.provider_id
)
SELECT TOP 10
    p.provider_id,
    p.provider_name,
    pr.Total_Revenue,
    rt.Average_Rating
FROM ProviderRevenue AS pr
INNER JOIN Providers AS p
    ON pr.provider_id = p.provider_id
LEFT JOIN ProviderRating AS rt
    ON pr.provider_id = rt.provider_id
ORDER BY pr.Total_Revenue DESC;


-- Monthly revenue with month-over-month growth %

WITH MonthlyRevenue AS
(
    SELECT
        YEAR(paid_at) AS Revenue_Year,
        MONTH(paid_at) AS Revenue_Month,
        SUM(amount_pkr) AS Total_Revenue
    FROM Payments
    GROUP BY YEAR(paid_at), MONTH(paid_at)
),
RevenueComparison AS
(
    SELECT
        Revenue_Year,
        Revenue_Month,
        Total_Revenue,
        LAG(Total_Revenue) OVER (
            ORDER BY Revenue_Year, Revenue_Month
        ) AS Previous_Month_Revenue
    FROM MonthlyRevenue
)
SELECT
    Revenue_Year,
    Revenue_Month,
    Total_Revenue,
    Previous_Month_Revenue,
    CASE
        WHEN Previous_Month_Revenue IS NULL OR Previous_Month_Revenue = 0
        THEN NULL
        ELSE
            (Total_Revenue - Previous_Month_Revenue) * 100.0
            / Previous_Month_Revenue
    END AS MoM_Growth_Percent
FROM RevenueComparison
ORDER BY Revenue_Year, Revenue_Month;

-- Top 3 services by revenue within each area (window function)

WITH ServiceAreaRevenue AS
(
    SELECT
        b.area,
        s.service_name,
        SUM(p.amount_pkr) AS Total_Revenue
    FROM Bookings AS b
    INNER JOIN Services AS s
        ON b.service_id = s.service_id
    INNER JOIN Payments AS p
        ON b.booking_id = p.booking_id
    GROUP BY b.area, s.service_name
),
RankedServices AS
(
    SELECT
        area,
        service_name,
        Total_Revenue,
        ROW_NUMBER() OVER (
            PARTITION BY area
            ORDER BY Total_Revenue DESC
        ) AS Service_Rank
    FROM ServiceAreaRevenue
)
SELECT
    area,
    service_name,
    Total_Revenue,
    Service_Rank
FROM RankedServices
WHERE Service_Rank <= 3
ORDER BY area, Service_Rank;

--Average quoted price per category.

SELECT
    s.category,
    AVG(b.quoted_price_pkr) AS Average_Quoted_Price
FROM Bookings AS b
INNER JOIN Services AS s
    ON b.service_id = s.service_id
GROUP BY s.category
ORDER BY Average_Quoted_Price DESC;

---- Customers with more than 10 bookings

SELECT
    c.customer_id,
    c.full_name,
    COUNT(b.booking_id) AS Total_Bookings
FROM Customers AS c
INNER JOIN Bookings AS b
    ON c.customer_id = b.customer_id
GROUP BY c.customer_id, c.full_name
HAVING COUNT(b.booking_id) > 10
ORDER BY Total_Bookings DESC;
