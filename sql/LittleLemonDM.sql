-- =====================================================================
--  Little Lemon Database Engineer Capstone
--  File   : sql/LittleLemonDM.sql
--  Author : Matthew Culbert
--  Target : MySQL 8.0+ (forward-engineered from diagrams/LittleLemonDM.mwb)
--  Purpose: Create the LittleLemonDB schema (7 normalized tables with
--           primary keys, foreign keys, indexes and CHECK constraints)
--           and seed every table with realistic sample data so that all
--           queries, views and stored procedures run out of the box.
--
--  Run    : mysql -u root -p < sql/LittleLemonDM.sql
-- =====================================================================

CREATE SCHEMA IF NOT EXISTS LittleLemonDB;
USE LittleLemonDB;

SET FOREIGN_KEY_CHECKS = 0;
DROP VIEW  IF EXISTS OrdersView;
DROP TABLE IF EXISTS OrderDeliveryStatus;
DROP TABLE IF EXISTS Orders;
DROP TABLE IF EXISTS Menus;
DROP TABLE IF EXISTS MenuItems;
DROP TABLE IF EXISTS Bookings;
DROP TABLE IF EXISTS Staff;
DROP TABLE IF EXISTS Customers;
SET FOREIGN_KEY_CHECKS = 1;

-- ---------------------------------------------------------------------
-- 1. Customers
-- ---------------------------------------------------------------------
CREATE TABLE Customers (
    CustomerID     INT          NOT NULL AUTO_INCREMENT,
    FullName       VARCHAR(100) NOT NULL,
    ContactNumber  VARCHAR(20)  NOT NULL,
    Email          VARCHAR(100) NOT NULL,
    PRIMARY KEY (CustomerID),
    UNIQUE KEY uq_customers_email (Email),
    KEY idx_customers_fullname (FullName)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- ---------------------------------------------------------------------
-- 2. Staff
-- ---------------------------------------------------------------------
CREATE TABLE Staff (
    StaffID   INT           NOT NULL AUTO_INCREMENT,
    FullName  VARCHAR(100)  NOT NULL,
    Role      VARCHAR(50)   NOT NULL,
    Salary    DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (StaffID),
    CONSTRAINT chk_staff_salary CHECK (Salary >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- ---------------------------------------------------------------------
-- 3. Bookings  (Customers 1:N Bookings, Staff 1:N Bookings)
--    A table can be booked only once per date.
-- ---------------------------------------------------------------------
CREATE TABLE Bookings (
    BookingID    INT  NOT NULL,
    BookingDate  DATE NOT NULL,
    TableNumber  INT  NOT NULL,
    CustomerID   INT  NOT NULL,
    StaffID      INT  NULL,
    PRIMARY KEY (BookingID),
    UNIQUE KEY uq_bookings_date_table (BookingDate, TableNumber),
    KEY idx_bookings_customer (CustomerID),
    KEY idx_bookings_staff (StaffID),
    CONSTRAINT fk_bookings_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_bookings_staff FOREIGN KEY (StaffID)
        REFERENCES Staff (StaffID) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT chk_bookings_table CHECK (TableNumber > 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- ---------------------------------------------------------------------
-- 4. MenuItems
-- ---------------------------------------------------------------------
CREATE TABLE MenuItems (
    MenuItemID   INT           NOT NULL AUTO_INCREMENT,
    CourseName   VARCHAR(50)   NOT NULL,
    StarterName  VARCHAR(100)  NOT NULL,
    DesertName   VARCHAR(100)  NOT NULL,
    DrinkName    VARCHAR(100)  NOT NULL,
    Price        DECIMAL(10,2) NOT NULL,
    PRIMARY KEY (MenuItemID),
    CONSTRAINT chk_menuitems_price CHECK (Price >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- ---------------------------------------------------------------------
-- 5. Menus  (MenuItems 1:N Menus)
-- ---------------------------------------------------------------------
CREATE TABLE Menus (
    MenuID      INT          NOT NULL AUTO_INCREMENT,
    MenuItemID  INT          NOT NULL,
    MenuName    VARCHAR(100) NOT NULL,
    Cuisine     VARCHAR(50)  NOT NULL,
    PRIMARY KEY (MenuID),
    KEY idx_menus_menuitem (MenuItemID),
    KEY idx_menus_cuisine (Cuisine),
    CONSTRAINT fk_menus_menuitem FOREIGN KEY (MenuItemID)
        REFERENCES MenuItems (MenuItemID) ON DELETE CASCADE ON UPDATE CASCADE
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- ---------------------------------------------------------------------
-- 6. Orders  (Customers 1:N Orders, Bookings 1:N Orders, Menus 1:N Orders)
-- ---------------------------------------------------------------------
CREATE TABLE Orders (
    OrderID     INT           NOT NULL,
    OrderDate   DATE          NOT NULL,
    Quantity    INT           NOT NULL,
    TotalCost   DECIMAL(10,2) NOT NULL,
    BookingID   INT           NULL,
    CustomerID  INT           NOT NULL,
    MenuID      INT           NOT NULL,
    PRIMARY KEY (OrderID),
    KEY idx_orders_booking (BookingID),
    KEY idx_orders_customer (CustomerID),
    KEY idx_orders_menu (MenuID),
    KEY idx_orders_date (OrderDate),
    CONSTRAINT fk_orders_booking FOREIGN KEY (BookingID)
        REFERENCES Bookings (BookingID) ON DELETE SET NULL ON UPDATE CASCADE,
    CONSTRAINT fk_orders_customer FOREIGN KEY (CustomerID)
        REFERENCES Customers (CustomerID) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT fk_orders_menu FOREIGN KEY (MenuID)
        REFERENCES Menus (MenuID) ON DELETE RESTRICT ON UPDATE CASCADE,
    CONSTRAINT chk_orders_quantity CHECK (Quantity > 0),
    CONSTRAINT chk_orders_totalcost CHECK (TotalCost >= 0)
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- ---------------------------------------------------------------------
-- 7. OrderDeliveryStatus  (Orders 1:N OrderDeliveryStatus)
-- ---------------------------------------------------------------------
CREATE TABLE OrderDeliveryStatus (
    DeliveryID      INT         NOT NULL AUTO_INCREMENT,
    DeliveryDate    DATE        NOT NULL,
    DeliveryStatus  VARCHAR(30) NOT NULL,
    OrderID         INT         NOT NULL,
    PRIMARY KEY (DeliveryID),
    KEY idx_delivery_order (OrderID),
    KEY idx_delivery_status (DeliveryStatus),
    CONSTRAINT fk_delivery_order FOREIGN KEY (OrderID)
        REFERENCES Orders (OrderID) ON DELETE CASCADE ON UPDATE CASCADE,
    CONSTRAINT chk_delivery_status CHECK (DeliveryStatus IN ('Pending', 'In Progress', 'Delivered', 'Cancelled'))
) ENGINE = InnoDB DEFAULT CHARSET = utf8mb4;

-- =====================================================================
--  Seed data
-- =====================================================================

INSERT INTO Customers (CustomerID, FullName, ContactNumber, Email) VALUES
 (1,  'Anna Iversen',    '555-0101', 'anna.iversen@example.com'),
 (2,  'Marco Rossi',     '555-0102', 'marco.rossi@example.com'),
 (3,  'Priya Sharma',    '555-0103', 'priya.sharma@example.com'),
 (4,  'James O''Connor', '555-0104', 'james.oconnor@example.com'),
 (5,  'Sofia Martinez',  '555-0105', 'sofia.martinez@example.com'),
 (6,  'Liam Chen',       '555-0106', 'liam.chen@example.com'),
 (7,  'Fatima Al-Sayed', '555-0107', 'fatima.alsayed@example.com'),
 (8,  'Noah Williams',   '555-0108', 'noah.williams@example.com'),
 (9,  'Emma Dubois',     '555-0109', 'emma.dubois@example.com'),
 (10, 'Hiro Tanaka',     '555-0110', 'hiro.tanaka@example.com'),
 (11, 'Olivia Brown',    '555-0111', 'olivia.brown@example.com'),
 (12, 'Lucas Silva',     '555-0112', 'lucas.silva@example.com');

INSERT INTO Staff (StaffID, FullName, Role, Salary) VALUES
 (1, 'Mario Rossi',     'Head Chef',        72000.00),
 (2, 'Adrian Cruz',     'Sous Chef',        58000.00),
 (3, 'Maya Patel',      'Restaurant Manager', 65000.00),
 (4, 'Daniel Kim',      'Head Waiter',      42000.00),
 (5, 'Chloe Nguyen',    'Waiter',           36000.00),
 (6, 'Ethan Brooks',    'Receptionist',     34000.00),
 (7, 'Sara Lopez',      'Delivery Driver',  32000.00);

INSERT INTO Bookings (BookingID, BookingDate, TableNumber, CustomerID, StaffID) VALUES
 (1,  '2026-11-10', 5,  1, 6),
 (2,  '2026-11-10', 3,  2, 4),
 (3,  '2026-11-11', 2,  3, 5),
 (4,  '2026-11-11', 7,  4, 4),
 (5,  '2026-11-12', 1,  5, 6),
 (6,  '2026-11-12', 4,  6, 5),
 (7,  '2026-11-13', 6,  7, 4),
 (8,  '2026-11-13', 8,  8, 6),
 (9,  '2026-11-14', 2,  9, 5),
 (10, '2026-11-14', 9,  10, 4),
 (11, '2026-11-15', 3,  11, 6),
 (12, '2026-11-15', 10, 12, 5),
 (13, '2026-11-16', 5,  2, 4),
 (14, '2026-11-16', 1,  1, 6),
 (15, '2026-11-17', 4,  3, 5);

INSERT INTO MenuItems (MenuItemID, CourseName, StarterName, DesertName, DrinkName, Price) VALUES
 (1,  'Greek Salad',      'Olives',            'Greek Yoghurt',     'Athens White Wine', 12.50),
 (2,  'Bean Soup',        'Flatbread',         'Ice Cream',         'Corfu Red Wine',    11.00),
 (3,  'Pizza',            'Minestrone',        'Cheesecake',        'Italian Coffee',    15.75),
 (4,  'Pasta Carbonara',  'Bruschetta',        'Tiramisu',          'Espresso',          14.25),
 (5,  'Grilled Fish',     'Tzatziki',          'Baklava',           'Lemonade',          18.90),
 (6,  'Lamb Kebab',       'Hummus',            'Turkish Delight',   'Mint Tea',          17.40),
 (7,  'Butter Chicken',   'Samosa',            'Gulab Jamun',       'Mango Lassi',       16.80),
 (8,  'Tacos al Pastor',  'Guacamole',         'Churros',           'Horchata',          13.60),
 (9,  'Sushi Platter',    'Miso Soup',         'Mochi',             'Green Tea',         21.00),
 (10, 'Lemon Dessert',    'Caprese Salad',     'Lemon Cake',        'Sparkling Water',    8.50),
 (11, 'Bruschetta',       'Tomato Soup',       'Panna Cotta',       'House Red Wine',    10.25),
 (12, 'Moussaka',         'Greek Salad',       'Loukoumades',       'Ouzo',              16.00);

INSERT INTO Menus (MenuID, MenuItemID, MenuName, Cuisine) VALUES
 (1,  1,  'Greek Salad',     'Greek'),
 (2,  2,  'Bean Soup',       'Greek'),
 (3,  3,  'Pizza',           'Italian'),
 (4,  4,  'Pasta Carbonara', 'Italian'),
 (5,  5,  'Grilled Fish',    'Greek'),
 (6,  6,  'Lamb Kebab',      'Turkish'),
 (7,  7,  'Butter Chicken',  'Indian'),
 (8,  8,  'Tacos al Pastor', 'Mexican'),
 (9,  9,  'Sushi Platter',   'Japanese'),
 (10, 10, 'Lemon Dessert',   'Greek'),
 (11, 11, 'Bruschetta',      'Italian'),
 (12, 12, 'Moussaka',        'Greek'),
 (13, 3,  'Lunch Specials',  'Italian'),
 (14, 7,  'Dinner Specials', 'Indian');

INSERT INTO Orders (OrderID, OrderDate, Quantity, TotalCost, BookingID, CustomerID, MenuID) VALUES
 (1,  '2026-11-10', 2,  25.00, 1,  1,  1),
 (2,  '2026-11-10', 5,  78.75, 2,  2,  3),
 (3,  '2026-11-11', 3,  42.75, 3,  3,  4),
 (4,  '2026-11-11', 1,  18.90, 4,  4,  5),
 (5,  '2026-11-12', 4,  69.60, 5,  5,  6),
 (6,  '2026-11-12', 6, 100.80, 6,  6,  7),
 (7,  '2026-11-13', 2,  27.20, 7,  7,  8),
 (8,  '2026-11-13', 3,  63.00, 8,  8,  9),
 (9,  '2026-11-14', 1,   8.50, 9,  9,  10),
 (10, '2026-11-14', 7,  71.75, 10, 10, 11),
 (11, '2026-11-15', 4,  64.00, 11, 11, 12),
 (12, '2026-11-15', 2,  22.00, 12, 12, 2),
 (13, '2026-11-16', 5,  78.75, 13, 2,  13),
 (14, '2026-11-16', 3,  50.40, 14, 1,  14),
 (15, '2026-11-17', 2,  31.50, 15, 3,  3),
 (16, '2026-11-18', 8, 100.00, NULL, 4,  1),
 (17, '2026-11-18', 1,  21.00, NULL, 5,  9),
 (18, '2026-11-19', 4,  57.00, NULL, 6,  4),
 (19, '2026-11-19', 3,  52.20, NULL, 7,  6),
 (20, '2026-11-20', 6,  81.60, NULL, 8,  8),
 (21, '2026-11-20', 2,  33.60, NULL, 2,  7),
 (22, '2026-11-21', 5,  62.50, NULL, 1,  1),
 (23, '2026-11-21', 1,  16.00, NULL, 9,  12),
 (24, '2026-11-22', 3,  47.25, NULL, 10, 3);

INSERT INTO OrderDeliveryStatus (DeliveryID, DeliveryDate, DeliveryStatus, OrderID) VALUES
 (1,  '2026-11-10', 'Delivered',   1),
 (2,  '2026-11-10', 'Delivered',   2),
 (3,  '2026-11-11', 'Delivered',   3),
 (4,  '2026-11-11', 'Delivered',   4),
 (5,  '2026-11-12', 'Delivered',   5),
 (6,  '2026-11-12', 'Delivered',   6),
 (7,  '2026-11-13', 'Delivered',   7),
 (8,  '2026-11-13', 'Cancelled',   8),
 (9,  '2026-11-14', 'Delivered',   9),
 (10, '2026-11-14', 'Delivered',   10),
 (11, '2026-11-15', 'Delivered',   11),
 (12, '2026-11-15', 'Delivered',   12),
 (13, '2026-11-16', 'Delivered',   13),
 (14, '2026-11-16', 'Delivered',   14),
 (15, '2026-11-17', 'Delivered',   15),
 (16, '2026-11-18', 'Delivered',   16),
 (17, '2026-11-18', 'In Progress', 17),
 (18, '2026-11-19', 'Delivered',   18),
 (19, '2026-11-19', 'In Progress', 19),
 (20, '2026-11-20', 'Pending',     20),
 (21, '2026-11-20', 'Delivered',   21),
 (22, '2026-11-21', 'Pending',     22),
 (23, '2026-11-21', 'Delivered',   23),
 (24, '2026-11-22', 'Pending',     24);

-- Keep AUTO_INCREMENT counters ahead of the seeded ids
ALTER TABLE Customers AUTO_INCREMENT = 100;
ALTER TABLE Staff AUTO_INCREMENT = 100;
ALTER TABLE MenuItems AUTO_INCREMENT = 100;
ALTER TABLE Menus AUTO_INCREMENT = 100;
ALTER TABLE OrderDeliveryStatus AUTO_INCREMENT = 100;

-- Quick sanity check
SELECT 'Customers' AS TableName, COUNT(*) AS RowsLoaded FROM Customers
UNION ALL SELECT 'Staff', COUNT(*) FROM Staff
UNION ALL SELECT 'Bookings', COUNT(*) FROM Bookings
UNION ALL SELECT 'MenuItems', COUNT(*) FROM MenuItems
UNION ALL SELECT 'Menus', COUNT(*) FROM Menus
UNION ALL SELECT 'Orders', COUNT(*) FROM Orders
UNION ALL SELECT 'OrderDeliveryStatus', COUNT(*) FROM OrderDeliveryStatus;
