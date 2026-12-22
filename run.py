"""Campaign lift pipeline: load -> quality gate -> SQL analysis -> Excel dashboard. Run: python run.py"""
import sys, time
from pathlib import Path
import duckdb
from openpyxl import Workbook
from openpyxl.chart import BarChart, LineChart, Reference
from openpyxl.styles import Font, PatternFill
from openpyxl.utils import get_column_letter

con = duckdb.connect("campaign.duckdb")
con.execute("SET memory_limit='6GB'"); con.execute("SET threads=4")

# 1. Load once. Later runs reuse the table.
if not con.execute("SELECT COUNT(*) FROM information_schema.tables WHERE table_name='raw_users'").fetchone()[0]:
    print("loading the CSV (first run only)...")
    con.execute("CREATE TABLE raw_users AS SELECT row_number() OVER () AS user_row, * FROM read_csv('data/criteo.csv.gz')")

con.execute("SET enable_progress_bar=false")
quality = con.execute(Path("sql/01_data_quality.sql").read_text(encoding="utf-8")).fetchall()
# 2. Quality gate: stop before analysing bad data.
if any(bad for _, bad in quality): sys.exit(f"STOPPED: a data quality check failed: {quality}")
con.execute(Path("sql/setup/user_cells.sql").read_text(encoding="utf-8"))

wb = Workbook(); wb.remove(wb.active)
for f in sorted(Path("sql").glob("*.sql")):
    t = time.time(); cur = con.execute(f.read_text(encoding="utf-8"))
    cols = [c[0] for c in cur.description]; data = cur.fetchall()
    print(f"\n== {f.stem} ({time.time()-t:.1f}s)\n" + " | ".join(cols))
    for r in data: print(" | ".join(str(v) for v in r))
    ws = wb.create_sheet(f.stem[:31]); ws.append(cols)
    for r in data: ws.append([float(v) if v is not None and not isinstance(v, (str, int)) else v for v in r])
    for c in ws[1]: c.font = Font(bold=True, color="FFFFFF"); c.fill = PatternFill("solid", fgColor="1F3A5F")
    for i, c in enumerate(cols, 1):
        ws.column_dimensions[get_column_letter(i)].width = max(len(c), *(len(str(r[i-1])) for r in data)) + 2
    ws.freeze_panes = "A2"
    def chart(kind, title, col, axis, x):
        ch = kind(); ch.title = title; ch.y_axis.title = axis; ch.x_axis.title = x; ch.legend = None
        ch.width, ch.height = 20, 9; ch.x_axis.delete = ch.y_axis.delete = False
        ch.add_data(Reference(ws, min_col=col, min_row=2, max_row=len(data)+1))
        ch.set_categories(Reference(ws, min_col=1, min_row=2, max_row=len(data)+1))
        ws.add_chart(ch, f"A{len(data)+4}")
    if f.stem.startswith("07"):
        chart(BarChart, "Extra visits per 100 users, by predicted response group (holdout)", cols.index("lift_points")+1, "points", "group (1 = most responsive)")
wb.save("campaign_dashboard.xlsx"); print("\nsaved campaign_dashboard.xlsx")
