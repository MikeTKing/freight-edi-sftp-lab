"""Generate a larger FICTIONAL dataset (30 days) with the same shape as the lab's tables, for dashboards.
Includes two planted incidents so a dashboard has something to find:
  1. XPO sends truncated files Aug 12-14 (partner transmission problem)
  2. FedEx Freight sends nothing Aug 20-21 (silent partner)
Usage: python tools/make_dashboard_data.py   (writes dashboard/data/*.csv, deterministic)"""
import csv, random
from datetime import date, datetime, timedelta
from pathlib import Path

random.seed(2026)
OUT = Path(__file__).resolve().parent.parent / "dashboard" / "data"; OUT.mkdir(parents=True, exist_ok=True)
CARRIERS = {  # name: (base files/weekday, base reject rate, mean transit hours)
    "Old Dominion Freight Line": (12, 0.03, 30), "Saia LTL Freight": (9, 0.05, 36),
    "XPO Logistics": (11, 0.04, 33), "FedEx Freight": (10, 0.02, 28)}
FAIL = [("Truncated file", 30), ("Empty file", 10), ("Unknown SCAC", 15),
        ("Duplicate resend", 25), ("Bad date", 10), ("Envelope mismatch", 10)]
STATES = ["GA", "AL", "TN", "NC", "SC", "FL", "TX", "OH", "IL", "VA"]
START = date(2026, 8, 1); DAYS = 30
ASOF = datetime(2026, 8, 31, 0, 0)

def pick_fail():
    r = random.uniform(0, sum(w for _, w in FAIL)); acc = 0
    for name, w in FAIL:
        acc += w
        if r <= acc: return name
    return FAIL[0][0]

files, fid = [], 1
for d in range(DAYS):
    day = START + timedelta(days=d); weekend = day.weekday() >= 5
    for carrier, (base, rej, _) in CARRIERS.items():
        if carrier == "FedEx Freight" and date(2026, 8, 20) <= day <= date(2026, 8, 21):
            continue                                              # incident 2: silent partner
        n = max(0, int(random.gauss(base * (0.35 if weekend else 1), 2)))
        for _ in range(n):
            rate = rej
            if carrier == "XPO Logistics" and date(2026, 8, 12) <= day <= date(2026, 8, 14):
                rate = 0.45                                       # incident 1: truncation spike
            status = "REJECTED" if random.random() < rate else "LOADED"
            ftype = ""
            if status == "REJECTED":
                ftype = "Truncated file" if (carrier == "XPO Logistics" and rate == 0.45 and random.random() < 0.85) else pick_fail()
            ts = datetime.combine(day, datetime.min.time()) + timedelta(minutes=random.randint(300, 1260))
            files.append([fid, ts.strftime("%Y-%m-%d %H:%M"), day.isoformat(), carrier, status, ftype]); fid += 1

with open(OUT / "edi_files.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["file_id", "received_at", "received_date", "carrier", "status", "failure_type"]); w.writerows(files)

ships = []
for i in range(1, 321):
    carrier, (_, _, mean) = random.choice(list(CARRIERS.items()))
    pickup = datetime.combine(START + timedelta(days=random.randint(0, 28)), datetime.min.time()) + timedelta(hours=random.randint(6, 18))
    transit = max(6, random.gauss(mean, 9) + (random.random() < 0.06) * random.randint(30, 60))   # a few late ones
    deliver = pickup + timedelta(hours=transit)
    if deliver > ASOF - timedelta(hours=6) or random.random() < 0.04:                 # not delivered yet
        status, delivered, tr = ("X6" if random.random() < 0.8 else "AF"), "", ""
        last = min(ASOF, pickup + timedelta(hours=random.randint(4, 40)))
        since = round((ASOF - last).total_seconds() / 3600)
    else:
        status, delivered, tr = "D1", deliver.strftime("%Y-%m-%d %H:%M"), round(transit, 1)
        since = round((ASOF - deliver).total_seconds() / 3600)
    o, de = random.sample(STATES, 2)
    ships.append([f"SHP{3000+i}", carrier, o, de, pickup.strftime("%Y-%m-%d %H:%M"), delivered, tr, status, since])

with open(OUT / "shipments.csv", "w", newline="") as f:
    w = csv.writer(f); w.writerow(["shipment_id", "carrier", "origin_state", "dest_state", "pickup_at",
                                   "delivered_at", "transit_hours", "current_status", "hours_since_update"]); w.writerows(ships)
print(f"files={len(files)} shipments={len(ships)} -> {OUT}")
