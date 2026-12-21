-- =====================================================================
--  Little Lemon Database Engineer Capstone
--  File   : sql/stored_procedures.sql
--  Author : Matthew Culbert
--  Target : MySQL 8.0+
--  Prerequisite: run sql/LittleLemonDM.sql first.
--
--  Contents
--    View               OrdersView
--    Stored procedure   GetMaxQuantity()
--    Prepared statement GetOrderDetail   (parameter: CustomerID)
--    Stored procedure   CancelOrder(IN order_id INT)
--    Stored procedure   CheckBooking(IN booking_date DATE, IN table_no INT)
--    Stored procedure   AddValidBooking(IN booking_date DATE, IN table_no INT, IN customer_id INT)
--    Stored procedure   ManageBooking(IN booking_date DATE, IN table_no INT)
--    Stored procedure   AddBooking(IN booking_id INT, IN customer_id INT, IN booking_date DATE, IN table_no INT)
--    Stored procedure   UpdateBooking(IN booking_id INT, IN booking_date DATE)
--    Stored procedure   CancelBooking(IN booking_id INT)
--
--  Run: mysql -u root -p < sql/stored_procedures.sql
-- =====================================================================

USE LittleLemonDB;

-- ---------------------------------------------------------------------
-- View: OrdersView
-- Orders with a quantity greater than 2 (OrderID, Quantity, Cost).
-- ---------------------------------------------------------------------
CREATE OR REPLACE VIEW OrdersView AS
SELECT
    OrderID,
    Quantity,
    TotalCost AS Cost
FROM Orders
WHERE Quantity > 2;

-- ---------------------------------------------------------------------
-- Drop existing routines so the script can be re-run safely
-- ---------------------------------------------------------------------
DROP PROCEDURE IF EXISTS GetMaxQuantity;
DROP PROCEDURE IF EXISTS CancelOrder;
DROP PROCEDURE IF EXISTS CheckBooking;
DROP PROCEDURE IF EXISTS AddValidBooking;
DROP PROCEDURE IF EXISTS ManageBooking;
DROP PROCEDURE IF EXISTS AddBooking;
DROP PROCEDURE IF EXISTS UpdateBooking;
DROP PROCEDURE IF EXISTS CancelBooking;

DELIMITER //

-- ---------------------------------------------------------------------
-- GetMaxQuantity()
-- Returns the maximum quantity ordered in any single order.
-- ---------------------------------------------------------------------
CREATE PROCEDURE GetMaxQuantity()
BEGIN
    SELECT MAX(Quantity) AS `Max Quantity in Order`
    FROM Orders;
END //

-- ---------------------------------------------------------------------
-- CancelOrder(IN order_id INT)
-- Deletes an order (its delivery record is removed by ON DELETE CASCADE)
-- and returns a confirmation message.
-- ---------------------------------------------------------------------
CREATE PROCEDURE CancelOrder(IN order_id INT)
BEGIN
    IF EXISTS (SELECT 1 FROM Orders WHERE OrderID = order_id) THEN
        DELETE FROM Orders WHERE OrderID = order_id;
        SELECT CONCAT('Order ', order_id, ' is cancelled') AS Confirmation;
    ELSE
        SELECT CONCAT('Order ', order_id, ' does not exist') AS Confirmation;
    END IF;
END //

-- ---------------------------------------------------------------------
-- CheckBooking(IN booking_date DATE, IN table_no INT)
-- Reports whether a table is already booked on a given date.
-- ---------------------------------------------------------------------
CREATE PROCEDURE CheckBooking(IN booking_date DATE, IN table_no INT)
BEGIN
    IF EXISTS (SELECT 1 FROM Bookings
               WHERE BookingDate = booking_date AND TableNumber = table_no) THEN
        SELECT CONCAT('Table ', table_no, ' is already booked on ', booking_date) AS `Booking Status`;
    ELSE
        SELECT CONCAT('Table ', table_no, ' is available on ', booking_date) AS `Booking Status`;
    END IF;
END //

-- ---------------------------------------------------------------------
-- AddValidBooking(IN booking_date DATE, IN table_no INT, IN customer_id INT)
-- Transactional booking: rolls back if the table is already booked on
-- that date or the customer does not exist; otherwise inserts and commits.
-- ---------------------------------------------------------------------
CREATE PROCEDURE AddValidBooking(IN booking_date DATE, IN table_no INT, IN customer_id INT)
BEGIN
    DECLARE table_status INT DEFAULT 0;
    DECLARE new_booking_id INT;

    START TRANSACTION;

    SELECT COUNT(*) INTO table_status
    FROM Bookings
    WHERE BookingDate = booking_date
      AND TableNumber = table_no
    FOR UPDATE;

    IF table_status > 0 THEN
        ROLLBACK;
        SELECT CONCAT('Table ', table_no, ' is already booked on ', booking_date,
                      ' - booking cancelled') AS `Booking Status`;
    ELSEIF NOT EXISTS (SELECT 1 FROM Customers WHERE CustomerID = customer_id) THEN
        ROLLBACK;
        SELECT CONCAT('Customer ', customer_id, ' does not exist - booking cancelled') AS `Booking Status`;
    ELSE
        SELECT COALESCE(MAX(BookingID), 0) + 1 INTO new_booking_id FROM Bookings;
        INSERT INTO Bookings (BookingID, BookingDate, TableNumber, CustomerID)
        VALUES (new_booking_id, booking_date, table_no, customer_id);
        COMMIT;
        SELECT CONCAT('Table ', table_no, ' is available on ', booking_date,
                      ' - booking ', new_booking_id, ' confirmed for customer ', customer_id) AS `Booking Status`;
    END IF;
END //

-- ---------------------------------------------------------------------
-- ManageBooking(IN booking_date DATE, IN table_no INT)
-- Checks and manages booking status: shows who holds the table on that
-- date, or reports that the table is free to book.
-- ---------------------------------------------------------------------
CREATE PROCEDURE ManageBooking(IN booking_date DATE, IN table_no INT)
BEGIN
    IF EXISTS (SELECT 1 FROM Bookings
               WHERE BookingDate = booking_date AND TableNumber = table_no) THEN
        SELECT
            b.BookingID,
            b.BookingDate,
            b.TableNumber,
            c.CustomerID,
            c.FullName,
            CONCAT('Table ', table_no, ' is already booked on ', booking_date) AS `Booking Status`
        FROM Bookings b
        JOIN Customers c ON c.CustomerID = b.CustomerID
        WHERE b.BookingDate = booking_date
          AND b.TableNumber = table_no;
    ELSE
        SELECT CONCAT('Table ', table_no, ' is available on ', booking_date,
                      ' - booking can be added') AS `Booking Status`;
    END IF;
END //

-- ---------------------------------------------------------------------
-- AddBooking(IN booking_id INT, IN customer_id INT, IN booking_date DATE, IN table_no INT)
-- Inserts a new booking after validating the id, the customer and table
-- availability; returns a confirmation message.
-- ---------------------------------------------------------------------
CREATE PROCEDURE AddBooking(IN booking_id INT, IN customer_id INT, IN booking_date DATE, IN table_no INT)
BEGIN
    IF EXISTS (SELECT 1 FROM Bookings WHERE BookingID = booking_id) THEN
        SELECT CONCAT('Booking ', booking_id, ' already exists - booking rejected') AS Confirmation;
    ELSEIF NOT EXISTS (SELECT 1 FROM Customers WHERE CustomerID = customer_id) THEN
        SELECT CONCAT('Customer ', customer_id, ' does not exist - booking rejected') AS Confirmation;
    ELSEIF EXISTS (SELECT 1 FROM Bookings
                   WHERE BookingDate = booking_date AND TableNumber = table_no) THEN
        SELECT CONCAT('Table ', table_no, ' is already booked on ', booking_date,
                      ' - booking rejected') AS Confirmation;
    ELSE
        INSERT INTO Bookings (BookingID, BookingDate, TableNumber, CustomerID)
        VALUES (booking_id, booking_date, table_no, customer_id);
        SELECT CONCAT('Booking ', booking_id, ' added: table ', table_no, ' on ', booking_date,
                      ' for customer ', customer_id) AS Confirmation;
    END IF;
END //

-- ---------------------------------------------------------------------
-- UpdateBooking(IN booking_id INT, IN booking_date DATE)
-- Moves an existing booking to a new date (same table), unless the table
-- is already booked on the new date; returns a confirmation message.
-- ---------------------------------------------------------------------
CREATE PROCEDURE UpdateBooking(IN booking_id INT, IN booking_date DATE)
BEGIN
    DECLARE booked_table INT;

    IF NOT EXISTS (SELECT 1 FROM Bookings WHERE BookingID = booking_id) THEN
        SELECT CONCAT('Booking ', booking_id, ' does not exist') AS Confirmation;
    ELSE
        SELECT TableNumber INTO booked_table FROM Bookings WHERE BookingID = booking_id;
        IF EXISTS (SELECT 1 FROM Bookings
                   WHERE BookingDate = booking_date
                     AND TableNumber = booked_table
                     AND BookingID <> booking_id) THEN
            SELECT CONCAT('Table ', booked_table, ' is already booked on ', booking_date,
                          ' - booking ', booking_id, ' not updated') AS Confirmation;
        ELSE
            UPDATE Bookings
            SET BookingDate = booking_date
            WHERE BookingID = booking_id;
            SELECT CONCAT('Booking ', booking_id, ' updated to ', booking_date) AS Confirmation;
        END IF;
    END IF;
END //

-- ---------------------------------------------------------------------
-- CancelBooking(IN booking_id INT)
-- Deletes a booking by id and returns a confirmation message.
-- ---------------------------------------------------------------------
CREATE PROCEDURE CancelBooking(IN booking_id INT)
BEGIN
    IF EXISTS (SELECT 1 FROM Bookings WHERE BookingID = booking_id) THEN
        DELETE FROM Bookings WHERE BookingID = booking_id;
        SELECT CONCAT('Booking ', booking_id, ' cancelled') AS Confirmation;
    ELSE
        SELECT CONCAT('Booking ', booking_id, ' does not exist') AS Confirmation;
    END IF;
END //

DELIMITER ;

-- ---------------------------------------------------------------------
-- Prepared statement: GetOrderDetail (by CustomerID)
-- Returns the order details for one customer. Change @CustomerID and
-- re-run EXECUTE to look up another customer.
-- ---------------------------------------------------------------------
PREPARE GetOrderDetail FROM
    'SELECT o.OrderID, o.OrderDate, o.Quantity, o.TotalCost AS Cost,
            c.FullName AS CustomerName, m.MenuName, m.Cuisine
     FROM Orders o
     JOIN Customers c ON c.CustomerID = o.CustomerID
     JOIN Menus m ON m.MenuID = o.MenuID
     WHERE o.CustomerID = ?
     ORDER BY o.OrderDate';

SET @CustomerID = 2;
EXECUTE GetOrderDetail USING @CustomerID;

-- ---------------------------------------------------------------------
-- Usage examples (commented out so loading this script does not change the seed data;
-- highlight and run any block in MySQL Workbench to try it)
-- ---------------------------------------------------------------------
-- SELECT * FROM OrdersView ORDER BY OrderID;
-- CALL GetMaxQuantity();
-- CALL CheckBooking('2026-11-12', 4);
-- CALL CheckBooking('2026-11-12', 9);
-- CALL ManageBooking('2026-11-10', 5);
-- CALL ManageBooking('2026-11-10', 6);
-- CALL AddBooking(20, 4, '2026-12-01', 3);
-- CALL AddBooking(21, 5, '2026-12-01', 3);      -- rejected: table already booked
-- CALL UpdateBooking(20, '2026-12-02');
-- CALL CancelBooking(20);
-- CALL AddValidBooking('2026-12-05', 6, 7);
-- CALL AddValidBooking('2026-12-05', 6, 8);      -- rolled back: table already booked
-- CALL CancelOrder(24);
DEALLOCATE PREPARE GetOrderDetail;
