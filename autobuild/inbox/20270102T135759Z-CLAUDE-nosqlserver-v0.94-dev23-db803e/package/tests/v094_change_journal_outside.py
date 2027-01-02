#!/usr/bin/env python3
"""Outside writer for v094_change_journal.rex: raw sqlite3, no engine.

Usage: outside.py DB MODE
  insert9      INSERT SHOP 9 and COMMIT
  rollback10   INSERT SHOP 10 inside a transaction, then ROLLBACK
  legacy       CREATE TABLE LEGACY (untracked) with two rows, COMMIT
  legacy4      INSERT LEGACY 4 and COMMIT
"""
import sqlite3
import sys

db, mode = sys.argv[1], sys.argv[2]
conn = sqlite3.connect(db)
if mode == "insert9":
    conn.execute("INSERT INTO SHOP VALUES (9, 'OUTSIDE', 1)")
    conn.commit()
elif mode == "rollback10":
    conn.execute("BEGIN")
    conn.execute("INSERT INTO SHOP VALUES (10, 'ROLLBACK', 1)")
    conn.rollback()
elif mode == "legacy":
    conn.execute(
        "CREATE TABLE LEGACY (ID INTEGER NOT NULL, NAME VARCHAR(20),"
        " PRIMARY KEY (ID))"
    )
    conn.execute("INSERT INTO LEGACY VALUES (1, 'OLD1')")
    conn.execute("INSERT INTO LEGACY VALUES (2, 'OLD2')")
    conn.commit()
elif mode == "legacy4":
    conn.execute("INSERT INTO LEGACY VALUES (4, 'OUTSIDE')")
    conn.commit()
else:
    sys.exit("unknown mode " + mode)
conn.close()
print("OUTSIDE OK", mode)
