"""Render diagrams/sales_dashboard.png: a static preview of the four-sheet
Tableau dashboard defined in tableau/LittleLemon_Dashboard.twb.

Sheets: Customer Sales (bar), Profit Chart (monthly line), Sales Bubble Chart,
Cuisine Sales and Profits (grouped bars).
"""
from pathlib import Path

import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
import matplotlib.ticker as mtick
import pandas as pd

ROOT = Path(__file__).resolve().parent.parent
df = pd.read_csv(ROOT / "data" / "LittleLemon_data.csv", parse_dates=["Order Date"])
df["Profit"] = df["Sales"] - df["Cost"]

GREEN, YELLOW, ORANGE, BLUE, DARK = "#495E57", "#F4CE14", "#EE9972", "#4E79A7", "#333333"
plt.rcParams.update({"font.family": "DejaVu Sans", "axes.edgecolor": "#BBBBBB", "axes.labelcolor": DARK,
                     "xtick.color": DARK, "ytick.color": DARK})

fig, axes = plt.subplots(2, 2, figsize=(18, 11), dpi=150)
fig.patch.set_facecolor("white")
fig.suptitle("Little Lemon  |  Sales Dashboard", fontsize=26, fontweight="bold", color=GREEN, x=0.02, ha="left")
fig.text(0.02, 0.925, f"{len(df):,} orders   |   {df['Order Date'].min():%b %Y} – {df['Order Date'].max():%b %Y}   •   "
         rf"Total sales \${df['Sales'].sum():,.0f}   |   Total profit \${df['Profit'].sum():,.0f}",
         fontsize=13, color="#555555")

# 1. Customer Sales - top 10 customers by sales
ax = axes[0, 0]
cust = df.groupby("Customer Name")["Sales"].sum().sort_values(ascending=False).head(10)[::-1]
bars = ax.barh(cust.index, cust.values, color=GREEN)
for b in bars:
    ax.text(b.get_width() + cust.max() * 0.01, b.get_y() + b.get_height() / 2, f"${b.get_width():,.0f}",
            va="center", fontsize=9, color=DARK)
ax.set_title("Customer Sales  (Top 10 customers)", loc="left", fontsize=15, fontweight="bold", color=GREEN)
ax.set_xlabel("Sales")
ax.xaxis.set_major_formatter(mtick.StrMethodFormatter("${x:,.0f}"))
ax.set_xlim(0, cust.max() * 1.15)

# 2. Profit Chart - monthly profit
ax = axes[0, 1]
monthly = df.set_index("Order Date")["Profit"].resample("MS").sum()
ax.plot(monthly.index, monthly.values, color=ORANGE, linewidth=2.5, marker="o", markersize=4)
ax.fill_between(monthly.index, monthly.values, color=ORANGE, alpha=0.18)
ax.set_title("Profit Chart  (Profit by month)", loc="left", fontsize=15, fontweight="bold", color="#C26A3D")
ax.set_ylabel("Profit = Sales − Cost")
ax.yaxis.set_major_formatter(mtick.StrMethodFormatter("${x:,.0f}"))
ax.grid(axis="y", color="#E5E5E5")

# 3. Sales Bubble Chart - course level: sales vs profit, size = quantity
ax = axes[1, 0]
course = df.groupby(["Course Name", "Cuisine Name"]).agg(Sales=("Sales", "sum"), Profit=("Profit", "sum"),
                                                     Quantity=("Quantity", "sum")).reset_index()
cuisines = sorted(course["Cuisine Name"].unique())
palette = dict(zip(cuisines, [GREEN, YELLOW, BLUE, ORANGE, "#B07AA1", "#76B7B2"]))
for cu in cuisines:
    sub = course[course["Cuisine Name"] == cu]
    ax.scatter(sub["Sales"], sub["Profit"], s=sub["Quantity"] * 1.6, color=palette[cu], alpha=0.75,
               edgecolor="white", linewidth=1.2, label=cu)
texts = [ax.text(r["Sales"], r["Profit"], r["Course Name"], fontsize=8.5, ha="center", color=DARK)
         for _, r in course.iterrows()]
try:
    from adjustText import adjust_text
    adjust_text(texts, ax=ax, expand=(1.3, 1.6),
                arrowprops=dict(arrowstyle="-", color="#999999", lw=0.6))
except ImportError:
    pass
ax.set_title("Sales Bubble Chart  (by course; bubble size = quantity sold)", loc="left", fontsize=15,
             fontweight="bold", color=GREEN)
ax.set_xlabel("Sales")
ax.set_ylabel("Profit")
ax.xaxis.set_major_formatter(mtick.StrMethodFormatter("${x:,.0f}"))
ax.yaxis.set_major_formatter(mtick.StrMethodFormatter("${x:,.0f}"))
ax.margins(0.15)
ax.legend(title="Cuisine", fontsize=9, title_fontsize=9, loc="lower right", frameon=False)
ax.grid(color="#EEEEEE")

# 4. Cuisine Sales and Profits
ax = axes[1, 1]
cui = df.groupby("Cuisine Name")[["Sales", "Profit"]].sum().sort_values("Sales", ascending=False)
x = range(len(cui))
w = 0.4
ax.bar([i - w / 2 for i in x], cui["Sales"], width=w, color=GREEN, label="Sales")
ax.bar([i + w / 2 for i in x], cui["Profit"], width=w, color=YELLOW, label="Profit")
ax.set_xticks(list(x))
ax.set_xticklabels(cui.index)
ax.set_title("Cuisine Sales and Profits", loc="left", fontsize=15, fontweight="bold", color=GREEN)
ax.yaxis.set_major_formatter(mtick.StrMethodFormatter("${x:,.0f}"))
ax.legend(frameon=False)
ax.grid(axis="y", color="#E5E5E5")

for ax in axes.flat:
    ax.spines["top"].set_visible(False)
    ax.spines["right"].set_visible(False)

fig.tight_layout(rect=(0, 0, 1, 0.91))
out = ROOT / "diagrams" / "sales_dashboard.png"
fig.savefig(out, facecolor="white")
print("wrote", out)
