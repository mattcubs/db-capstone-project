"""Generate the Little Lemon sales dataset used by the Tableau dashboard.

Writes data/LittleLemon_data.csv and data/LittleLemon_data.xlsx (sheet 'Orders')
with the columns expected by tableau/LittleLemon_Dashboard.twb.
Deterministic (seeded) so the files can be regenerated exactly.
"""
import random
from datetime import date, timedelta
from pathlib import Path

import pandas as pd

rng = random.Random(42)
HERE = Path(__file__).resolve().parent

MENU = [
    # cuisine, course, starter, dessert, drink, sides, unit cost
    ("Greek", "Greek salad", "Olives", "Greek yoghurt", "Athens White wine", "Tapas", 12.50),
    ("Greek", "Bean soup", "Flatbread", "Ice cream", "Corfu Red Wine", "Potato salad", 11.00),
    ("Greek", "Grilled fish", "Tzatziki", "Baklava", "Lemonade", "Greek salad", 18.90),
    ("Greek", "Lemon dessert", "Caprese Salad", "Lemon Cake", "Sparkling Water", "Fruit platter", 8.50),
    ("Greek", "Moussaka", "Greek salad", "Loukoumades", "Ouzo", "Pita", 16.00),
    ("Italian", "Pizza", "Minestrone", "Cheesecake", "Italian Coffee", "Bruschetta", 15.75),
    ("Italian", "Pasta Carbonara", "Bruschetta", "Tiramisu", "Espresso", "Garlic bread", 14.25),
    ("Italian", "Bruschetta", "Tomato Soup", "Panna Cotta", "House Red Wine", "Olives", 10.25),
    ("Turkish", "Lamb Kebab", "Hummus", "Turkish Delight", "Mint Tea", "Pita", 17.40),
    ("Indian", "Butter Chicken", "Samosa", "Gulab Jamun", "Mango Lassi", "Naan", 16.80),
    ("Mexican", "Tacos al Pastor", "Guacamole", "Churros", "Horchata", "Rice and beans", 13.60),
    ("Japanese", "Sushi Platter", "Miso Soup", "Mochi", "Green Tea", "Edamame", 21.00),
]
# Relative popularity per cuisine (Greek/Italian dominate the Little Lemon menu)
WEIGHTS = [14, 9, 8, 6, 6, 16, 12, 6, 7, 8, 5, 3]

FIRST = ["Anna", "Marco", "Priya", "James", "Sofia", "Liam", "Fatima", "Noah", "Emma", "Hiro", "Olivia", "Lucas",
         "Mia", "Ethan", "Chloe", "Daniel", "Sara", "Maya", "Adrian", "Laney", "Giacopo", "Isla", "Omar", "Nina",
         "Leo", "Zoe", "Kai", "Elena", "Ravi", "Grace", "Tom", "Aisha", "Victor", "Hannah", "Samuel", "Julia"]
LAST = ["Iversen", "Rossi", "Sharma", "O'Connor", "Martinez", "Chen", "Al-Sayed", "Williams", "Dubois", "Tanaka",
        "Brown", "Silva", "Patel", "Kim", "Nguyen", "Brooks", "Lopez", "Fadden", "Bramich", "Novak", "Khan",
        "Garcia", "Muller", "Andersson", "Costa", "Ivanov", "Nakamura", "Okafor"]
PLACES = [("Chicago", "United States", "US"), ("St. Petersburg", "United States", "US"), ("Toronto", "Canada", "CA"),
          ("London", "United Kingdom", "GB"), ("Athens", "Greece", "GR"), ("Rome", "Italy", "IT"),
          ("Paris", "France", "FR"), ("Berlin", "Germany", "DE"), ("Madrid", "Spain", "ES"),
          ("Sydney", "Australia", "AU"), ("Dubai", "United Arab Emirates", "AE"), ("Tokyo", "Japan", "JP")]

customers = []
for i in range(60):
    city, country, cc = rng.choice(PLACES)
    first, last = rng.choice(FIRST), rng.choice(LAST)
    customers.append({
        "Customer ID": f"{rng.randint(10,99)}-{rng.randint(100,999)}-{rng.randint(1000,9999)}",
        "Customer Name": f"{first} {last}",
        "City": city, "Country": country, "Country Code": cc,
        "Postal Code": str(rng.randint(10000, 99999)),
    })
# give a few customers more orders so the customer sales chart has clear leaders
cust_weights = [6 if i < 8 else (3 if i < 20 else 1) for i in range(len(customers))]

rows = []
start = date(2025, 1, 1)
for n in range(1, 1501):
    c = rng.choices(customers, weights=cust_weights)[0]
    cuisine, course, starter, dessert, drink, sides, unit = rng.choices(MENU, weights=WEIGHTS)[0]
    qty = rng.choices([1, 2, 3, 4, 5, 6, 7, 8], weights=[18, 24, 20, 14, 10, 7, 4, 3])[0]
    discount = rng.choice([0, 0, 0, 5, 10, 10, 15, 20])
    cost = round(unit * qty * 0.62, 2)                       # food + labour cost
    sales = round(unit * qty * (1 - discount / 100), 2)      # revenue after discount
    order_date = start + timedelta(days=rng.randint(0, 729))
    delivery_date = order_date + timedelta(days=rng.randint(0, 3))
    rows.append({
        "Row Number": n,
        "Order ID": f"{rng.randint(10,99)}-{rng.randint(100,999)}-{rng.randint(1000,9999)}",
        "Order Date": order_date,
        "Delivery Date": delivery_date,
        **c,
        "Cost": cost,
        "Sales": sales,
        "Quantity": qty,
        "Discount": discount,
        "Delivery Cost": round(rng.uniform(3, 15) + 0.8 * qty, 2),
        "Course Name": course,
        "Cuisine Name": cuisine,
        "Starter Name": starter,
        "Desert Name": dessert,
        "Drink": drink,
        "Sides": sides,
    })

cols = ["Row Number", "Order ID", "Order Date", "Delivery Date", "Customer ID", "Customer Name", "City", "Country",
        "Postal Code", "Country Code", "Cost", "Sales", "Quantity", "Discount", "Delivery Cost", "Course Name",
        "Cuisine Name", "Starter Name", "Desert Name", "Drink", "Sides"]
df = pd.DataFrame(rows)[cols].sort_values("Order Date", kind="stable").reset_index(drop=True)
df["Row Number"] = range(1, len(df) + 1)
# column order matching the Tableau workbook: Country Code before Postal Code? keep workbook order
df = df[["Row Number", "Order ID", "Order Date", "Delivery Date", "Customer ID", "Customer Name", "City", "Country",
         "Postal Code", "Country Code", "Cost", "Sales", "Quantity", "Discount", "Delivery Cost", "Course Name",
         "Cuisine Name", "Starter Name", "Desert Name", "Drink", "Sides"]]
df.to_csv(HERE / "LittleLemon_data.csv", index=False, date_format="%Y-%m-%d")
with pd.ExcelWriter(HERE / "LittleLemon_data.xlsx", engine="openpyxl", date_format="yyyy-mm-dd") as xw:
    df.to_excel(xw, sheet_name="Orders", index=False)
print(df.shape, "rows written")
print(df.head(3).to_string())
