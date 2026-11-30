"""Generate sample X12 214 files: good ones plus deliberately broken ones for troubleshooting practice."""
from pathlib import Path
OUT = Path(__file__).parent / "inbound"; OUT.mkdir(exist_ok=True)

def edi(ctrl, ship, pro, scac, events, se_override=None, iea_ctrl=None, sender="ACMECARRIER"):
    body = [f"ST*214*0001", f"B10*{pro}*{ship}*{scac}"]
    for code, d, t, city, st in events:
        body += [f"AT7*{code}*NS***{d}*{t}*ET", f"MS1*{city}*{st}*US"]
    se = se_override if se_override is not None else len(body) + 1
    segs = [f"ISA*00*          *00*          *ZZ*{sender:<15}*ZZ*FREIGHTCO      *260801*0900*U*00401*{ctrl}*0*P*>",
            "GS*QM*" + sender + "*FREIGHTCO*20260801*0900*1*X*004010"] + body + \
           [f"SE*{se}*0001", "GE*1*1", f"IEA*1*{iea_ctrl or ctrl}"]
    return "~\n".join(segs) + "~\n"

def w(name, text): (OUT / name).write_text(text)

good = [("000000101","SHP1001","PRO55001","ODFL",[("AF","20260801","0800","Atlanta","GA"),("X6","20260801","1400","Macon","GA"),("D1","20260802","0930","Savannah","GA")]),
        ("000000102","SHP1002","PRO55002","SAIA",[("AF","20260801","0915","Conyers","GA"),("X6","20260802","1000","Charlotte","NC")]),
        ("000000103","SHP1003","PRO55003","XPOL",[("AF","20260801","1100","Lithonia","GA"),("D1","20260801","1730","Birmingham","AL")]),
        ("000000104","SHP1004","PRO55004","FXFE",[("AF","20260731","0700","Atlanta","GA"),("X6","20260801","0600","Nashville","TN")])]
for c,s,p,sc,ev in good: w(f"214_{s}.edi", edi(c,s,p,sc,ev))

# Broken files (one realistic failure mode each)
w("214_BAD_truncated.edi", edi("000000201","SHP2001","PRO66001","ODFL",[("AF","20260801","0800","Atlanta","GA")], se_override=9))
w("214_SHP1001_resend_DUPLICATE.edi", edi("000000101","SHP1001","PRO55001","ODFL",[("AF","20260801","0800","Atlanta","GA")]))
w("214_BAD_unknown_scac.edi", edi("000000203","SHP2003","PRO66003","ZZZZ",[("AF","20260801","0800","Atlanta","GA")]))
w("214_BAD_date.edi", edi("000000204","SHP2004","PRO66004","SAIA",[("AF","20261301","0800","Atlanta","GA")]))
w("214_BAD_control_mismatch.edi", edi("000000205","SHP2005","PRO66005","XPOL",[("AF","20260801","0800","Atlanta","GA")], iea_ctrl="000000999"))
w("214_BAD_empty.edi", "")
print("generated", len(list(OUT.glob('*.edi'))), "files in", OUT)
