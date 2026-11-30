"""Minimal X12 214 (Transportation Carrier Shipment Status) parser + validator."""
from dataclasses import dataclass, field
from datetime import datetime


class EdiError(Exception):
    """Raised when a file cannot be accepted. Message is what support sees."""


@dataclass
class Event:
    status_code: str
    event_at: str
    city: str = ""
    state: str = ""


@dataclass
class Shipment214:
    isa_control: str
    sender_id: str
    pro_number: str
    shipment_id: str
    scac: str
    events: list = field(default_factory=list)


def parse_214(text: str) -> Shipment214:
    text = text.strip()
    if not text:
        raise EdiError("File is empty (0 bytes) - partner likely sent a failed transmission")
    if not text.startswith("ISA") or len(text) < 106:
        raise EdiError("Not a valid X12 interchange: missing or short ISA header")
    elem, seg_term = text[3], text[105]
    segs = [s.strip() for s in text.split(seg_term) if s.strip()]
    rows = [s.split(elem) for s in segs]
    by_id = {}
    for r in rows:
        by_id.setdefault(r[0], []).append(r)

    for needed in ("ISA", "GS", "ST", "SE", "GE", "IEA"):
        if needed not in by_id:
            raise EdiError(f"Truncated file: missing {needed} segment")

    isa, iea = by_id["ISA"][0], by_id["IEA"][0]
    if isa[13] != iea[2]:
        raise EdiError(f"Control number mismatch: ISA13={isa[13]} IEA02={iea[2]}")

    st_idx = next(i for i, r in enumerate(rows) if r[0] == "ST")
    se_idx = next(i for i, r in enumerate(rows) if r[0] == "SE")
    declared, actual = int(by_id["SE"][0][1]), se_idx - st_idx + 1
    if declared != actual:
        raise EdiError(f"Segment count mismatch: SE says {declared}, file has {actual}")
    if by_id["ST"][0][1] != "214":
        raise EdiError(f"Unexpected transaction set {by_id['ST'][0][1]} (expected 214)")

    if "B10" not in by_id or "AT7" not in by_id:
        raise EdiError("Required segment missing: B10 (shipment id) and AT7 (status) are mandatory")
    b10 = by_id["B10"][0]
    ship = Shipment214(isa[13], isa[6].strip(), b10[1], b10[2], b10[3])

    # Pair each AT7 with the MS1 (location) that follows it, if any
    for i, r in enumerate(rows):
        if r[0] != "AT7":
            continue
        try:
            dt = datetime.strptime(r[5] + r[6], "%Y%m%d%H%M")
        except (ValueError, IndexError):
            raise EdiError(f"Invalid date/time in AT7 segment: {'*'.join(r)}")
        city = state = ""
        if i + 1 < len(rows) and rows[i + 1][0] == "MS1":
            city, state = rows[i + 1][1], rows[i + 1][2]
        ship.events.append(Event(r[1], dt.strftime("%Y-%m-%d %H:%M"), city, state))
    return ship
