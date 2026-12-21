-- =====================================================================
--  Little Lemon Database Engineer Capstone - report and task queries
--  Author: Matthew Culbert
--  Run after sql/LittleLemonDM.sql and sql/stored_procedures.sql
-- =====================================================================
USE LittleLemonDB;

-- 1. Virtual table OrdersView: orders with Quantity > 2
SELECT OrderID, Quantity, Cost
FROM OrdersView
ORDER BY OrderID;

-- 2. Customers with orders that cost more than $60 (sorted by cost)
SELECT c.CustomerID,
       c.FullName,
       o.OrderID,
       o.TotalCost AS Cost,
       m.MenuName,
       m.Cuisine
FROM Customers c
INNER JOIN Orders o ON o.CustomerID = c.CustomerID
INNER JOIN Menus  m ON m.MenuID = o.MenuID
WHERE o.TotalCost > 60
ORDER BY o.TotalCost ASC;

-- 3. Menus that appear in more than two orders (ANY subquery)
SELECT MenuName
FROM Menus
WHERE MenuID = ANY (
    SELECT MenuID
    FROM Orders
    GROUP BY MenuID
    HAVING COUNT(*) > 2
);

-- 4. GetOrderDetail prepared statement: order details for one customer
PREPARE GetOrderDetail FROM
    'SELECT o.OrderID, o.OrderDate, o.Quantity, o.TotalCost AS Cost,
            c.FullName AS CustomerName, m.MenuName, m.Cuisine
     FROM Orders o
     JOIN Customers c ON c.CustomerID = o.CustomerID
     JOIN Menus m ON m.MenuID = o.MenuID
     WHERE o.CustomerID = ?
     ORDER BY o.OrderDate';
SET @CustomerID = 1;
EXECUTE GetOrderDetail USING @CustomerID;
DEALLOCATE PREPARE GetOrderDetail;

-- 5. Stored procedure calls
CALL GetMaxQuantity();
CALL CheckBooking('2026-11-12', 4);     -- already booked
CALL CheckBooking('2026-11-12', 9);     -- available
CALL ManageBooking('2026-11-10', 5);    -- shows the customer holding the table
CALL ManageBooking('2026-11-10', 6);    -- available

-- 6. Booking lifecycle (add -> update -> cancel)
CALL AddBooking(20, 4, '2026-12-01', 3);
CALL AddBooking(21, 5, '2026-12-01', 3);   -- rejected: table 3 already booked on 2026-12-01
CALL UpdateBooking(20, '2026-12-02');
CALL CancelBooking(20);

-- 7. Transactional booking
CALL AddValidBooking('2026-12-05', 6, 7);  -- confirmed
CALL AddValidBooking('2026-12-05', 6, 8);  -- rolled back: table already booked

-- 8. Cancel an order
CALL CancelOrder(24);
CALL CancelOrder(24);                      -- already cancelled

-- 9. Delivery status summary
SELECT d.DeliveryStatus, COUNT(*) AS Orders
FROM OrderDeliveryStatus d
GROUP BY d.DeliveryStatus
ORDER BY Orders DESC;

-- 10. Sales and quantity by cuisine
SELECT m.Cuisine,
       COUNT(o.OrderID)  AS Orders,
       SUM(o.Quantity)   AS ItemsSold,
       SUM(o.TotalCost)  AS Sales
FROM Orders o
JOIN Menus m ON m.MenuID = o.MenuID
GROUP BY m.Cuisine
ORDER BY Sales DESC;
