# Little Lemon Database Engineer Capstone

**Author:** Matthew Culbert  
**Course:** Meta Database Engineer Professional Certificate — *Database Engineer Capstone* (Coursera)

## Project overview

Little Lemon is a Mediterranean restaurant that needs a relational database to manage its customers,
staff, table bookings, menus, orders and deliveries. This repository contains the complete database
solution:

- a normalized **MySQL 8.0** schema (`LittleLemonDB`) with 7 tables, primary keys, foreign keys,
  indexes and constraints, seeded with realistic sample data;
- a **view**, a **prepared statement** and **8 stored procedures** for reporting and for the table
  booking system (including a transactional booking that rolls back when a table is already booked);
- the **Entity-Relationship Diagram** (PNG) and the **MySQL Workbench model** (`.mwb`);
- a **Python client** (Jupyter notebook) that uses `mysql.connector` connection pooling to query the
  database and call the stored procedures;
- a **Tableau sales dashboard** with four worksheets (Customer Sales, Profit Chart, Sales Bubble Chart,
  Cuisine Sales and Profits) built on a 1,500-row sales dataset.

## Architecture

```
                 ┌──────────────────────────┐        ┌──────────────────────────┐
                 │  Python client           │        │  Tableau dashboard       │
                 │  client/LittleLemonDB    │        │  tableau/LittleLemon_    │
                 │  Client.ipynb            │        │  Dashboard.twb           │
                 │  (mysql.connector pool)  │        │  data/LittleLemon_data   │
                 └────────────┬─────────────┘        └──────────────────────────┘
                              │ SQL / CALL
                 ┌────────────▼─────────────┐
                 │  MySQL 8.0 – LittleLemonDB│
                 │  tables • view • procs   │
                 └────────────▲─────────────┘
                              │ forward engineered from
                 ┌────────────┴─────────────┐
                 │  diagrams/LittleLemonDM  │
                 │  .mwb  +  ER diagram PNG │
                 └──────────────────────────┘
```

### Data model

| Table | Purpose | Primary key | Foreign keys |
|---|---|---|---|
| `Customers` | Customer contact details | `CustomerID` | — |
| `Staff` | Employees, roles and salaries | `StaffID` | — |
| `Bookings` | Table reservations (one table per date) | `BookingID` | `CustomerID` → `Customers`, `StaffID` → `Staff` |
| `MenuItems` | Course, starter, dessert, drink and price | `MenuItemID` | — |
| `Menus` | Menu entries and cuisine | `MenuID` | `MenuItemID` → `MenuItems` |
| `Orders` | Customer orders | `OrderID` | `BookingID` → `Bookings`, `CustomerID` → `Customers`, `MenuID` → `Menus` |
| `OrderDeliveryStatus` | Delivery date and status per order | `DeliveryID` | `OrderID` → `Orders` |

Relationships (all one-to-many):

- `Customers` 1 ──< `Bookings` and `Customers` 1 ──< `Orders`
- `Staff` 1 ──< `Bookings` (optional staff member)
- `Bookings` 1 ──< `Orders` (optional booking)
- `Menus` 1 ──< `Orders`
- `MenuItems` 1 ──< `Menus`
- `Orders` 1 ──< `OrderDeliveryStatus`

## Entity-Relationship Diagram

![Little Lemon ER Diagram](diagrams/LittleLemonERDiagram.png)

The MySQL Workbench model is in [`diagrams/LittleLemonDM.mwb`](diagrams/LittleLemonDM.mwb)
(open it with *File → Open Model* in MySQL Workbench). The Graphviz source of the diagram is
[`diagrams/LittleLemonERDiagram.dot`](diagrams/LittleLemonERDiagram.dot).

## Sales dashboard

![Little Lemon Sales Dashboard](diagrams/sales_dashboard.png)

The Tableau workbook [`tableau/LittleLemon_Dashboard.twb`](tableau/LittleLemon_Dashboard.twb) defines the
four worksheets and the interactive dashboard on top of [`data/LittleLemon_data.xlsx`](data/LittleLemon_data.xlsx)
(also provided as [`data/LittleLemon_data.csv`](data/LittleLemon_data.csv)):

| Worksheet | Description |
|---|---|
| **Customer Sales** | Horizontal bar chart of total sales by customer (top customers) |
| **Profit Chart** | Monthly profit trend, where Profit = Sales − Cost |
| **Sales Bubble Chart** | Bubble chart of sales vs. profit by course; bubble size = quantity sold, colour = cuisine |
| **Cuisine Sales and Profits** | Grouped bars comparing sales and profit for each cuisine |

## Repository structure

```
db-capstone-project/
├── README.md
├── requirements.txt
├── sql/
│   ├── LittleLemonDM.sql        # schema + seed data
│   ├── stored_procedures.sql    # view, prepared statement, stored procedures
│   └── queries.sql              # report queries and procedure demonstrations
├── diagrams/
│   ├── LittleLemonERDiagram.png # ER diagram
│   ├── LittleLemonERDiagram.dot # Graphviz source for the ER diagram
│   ├── LittleLemonDM.mwb        # MySQL Workbench model
│   ├── sales_dashboard.png      # dashboard preview
├── tableau/
│   └── LittleLemon_Dashboard.twb
├── data/
│   ├── LittleLemon_data.csv
│   ├── LittleLemon_data.xlsx
│   └── generate_sales_data.py   # regenerates the sales dataset
└── client/
    └── LittleLemonDBClient.ipynb
```

## Setup instructions

### 1. Create and populate the database

Requires MySQL 8.0 (or compatible) and MySQL Workbench or the `mysql` CLI.

```bash
mysql -u root -p < sql/LittleLemonDM.sql
mysql -u root -p < sql/stored_procedures.sql
```

Or in MySQL Workbench: open each file and click the lightning-bolt **Execute** button, starting with
`sql/LittleLemonDM.sql`. Both scripts can be re-run safely.

### 2. Run the report queries and procedures

```bash
mysql -u root -p < sql/queries.sql
```

### 3. Run the Python client

```bash
pip install -r requirements.txt
export LL_DB_USER=root
export LL_DB_PASSWORD='your-mysql-password'   # read from the environment, never stored in the notebook
jupyter notebook client/LittleLemonDBClient.ipynb
```

### 4. Open the Tableau dashboard

Open `tableau/LittleLemon_Dashboard.twb` in Tableau Desktop / Tableau Public. If Tableau asks for the
data source, point it to `data/LittleLemon_data.xlsx` (sheet `Orders`).

## Stored procedures, view and prepared statement

| Name | Type | Parameters | Description | Example |
|---|---|---|---|---|
| `OrdersView` | View | — | `OrderID`, `Quantity`, `Cost` for all orders with `Quantity > 2` | `SELECT * FROM OrdersView;` |
| `GetMaxQuantity` | Stored procedure | — | Returns the maximum quantity ordered in a single order | `CALL GetMaxQuantity();` |
| `GetOrderDetail` | Prepared statement | `CustomerID` | Returns the order details (date, quantity, cost, menu, cuisine) for one customer | `SET @CustomerID = 2; EXECUTE GetOrderDetail USING @CustomerID;` |
| `CancelOrder` | Stored procedure | `IN order_id INT` | Deletes an order and returns a confirmation message | `CALL CancelOrder(24);` |
| `CheckBooking` | Stored procedure | `IN booking_date DATE, IN table_no INT` | Reports whether a table is already booked on a date | `CALL CheckBooking('2026-11-12', 4);` |
| `AddValidBooking` | Stored procedure (transaction) | `IN booking_date DATE, IN table_no INT, IN customer_id INT` | Starts a transaction, inserts the booking and `COMMIT`s if the table is free; `ROLLBACK`s if the table is already booked or the customer does not exist | `CALL AddValidBooking('2026-12-05', 6, 7);` |
| `ManageBooking` | Stored procedure | `IN booking_date DATE, IN table_no INT` | Checks and manages booking status: shows the booking and customer holding the table, or reports that it is available | `CALL ManageBooking('2026-11-10', 5);` |
| `AddBooking` | Stored procedure | `IN booking_id INT, IN customer_id INT, IN booking_date DATE, IN table_no INT` | Inserts a new booking after checking the booking id, customer and table availability; returns a confirmation message | `CALL AddBooking(20, 4, '2026-12-01', 3);` |
| `UpdateBooking` | Stored procedure | `IN booking_id INT, IN booking_date DATE` | Updates the date of an existing booking (if the table is free on the new date) and returns a confirmation message | `CALL UpdateBooking(20, '2026-12-02');` |
| `CancelBooking` | Stored procedure | `IN booking_id INT` | Deletes a booking by id and returns a confirmation message | `CALL CancelBooking(20);` |

### Sample output

```text
mysql> CALL CheckBooking('2026-11-12', 4);
+-----------------------------------------+
| Booking Status                          |
+-----------------------------------------+
| Table 4 is already booked on 2026-11-12 |
+-----------------------------------------+

mysql> CALL AddValidBooking('2026-12-05', 6, 7);
+-------------------------------------------------------------------------+
| Booking Status                                                          |
+-------------------------------------------------------------------------+
| Table 6 is available on 2026-12-05 - booking 16 confirmed for customer 7 |
+-------------------------------------------------------------------------+

mysql> CALL AddValidBooking('2026-12-05', 6, 8);
+---------------------------------------------------------------+
| Booking Status                                                |
+---------------------------------------------------------------+
| Table 6 is already booked on 2026-12-05 - booking cancelled   |
+---------------------------------------------------------------+
```

## Python client

[`client/LittleLemonDBClient.ipynb`](client/LittleLemonDBClient.ipynb) demonstrates:

1. creating a `mysql.connector.pooling.MySQLConnectionPool`;
2. querying `OrdersView`;
3. listing high-value customers with orders where `TotalCost > 60`;
4. calling `GetMaxQuantity()`, `AddBooking()`, `UpdateBooking()` and `CancelBooking()`.

The notebook is committed with its outputs so results can be reviewed without a local MySQL server.

## Verification

All SQL scripts were executed end-to-end against a SQL server (MariaDB 11.8, MySQL-compatible) and the
notebook was executed against the seeded database with no errors.
