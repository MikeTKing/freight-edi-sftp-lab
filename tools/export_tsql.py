"""Export the SQLite lab.db contents to a T-SQL data script for SQL Server.
Usage: python tools/export_tsql.py lab.db sqlserver/03_data.sql
(Run python run_demo.py first so lab.db exists; the demo deletes it at the start of each run.)"""
import sqlite3, sys

def lit(v):
    if v is None: return "NULL"
    if isinstance(v, (int, float)): return str(v)
    return "N'" + str(v).replace("'", "''") + "'"

def main(db_path="lab.db", out="sqlserver/03_data.sql"):
    db = sqlite3.connect(db_path)
    lines = ["USE FreightEdiLab;", "GO", "SET NOCOUNT ON;", "GO"]
    spec = [("carriers", "scac,name,edi_partner", False),
            ("edi_files", "file_id,filename,isa_control,sender_id,status,error_message,received_at", True),
            ("shipments", "shipment_id,pro_number,scac,last_status,last_event_at", False),
            ("shipment_events", "event_id,shipment_id,file_id,status_code,event_at,city,state", True)]
    for table, cols, identity in spec:
        rows = db.execute(f"SELECT {cols} FROM {table}").fetchall()
        if identity: lines.append(f"SET IDENTITY_INSERT dbo.{table} ON;")
        for r in rows:
            lines.append(f"INSERT dbo.{table} ({cols}) VALUES ({', '.join(lit(v) for v in r)});")
        if identity: lines.append(f"SET IDENTITY_INSERT dbo.{table} OFF;")
        lines.append("GO")
    open(out, "w", encoding="utf-8").write("\n".join(lines) + "\n")
    print("wrote", out)

if __name__ == "__main__":
    main(*sys.argv[1:3])
