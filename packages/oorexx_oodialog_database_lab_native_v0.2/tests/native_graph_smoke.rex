/* Native Database Lab graph/model qualification against real NoSQLServer.
 * Architecture: Tom Dyer. Code: ChatGPT (GPT-6). */
parse arg root
if root == "" then do
  say "FAIL: disposable root required"
  exit 2
end
checks = 0; failures = 0
lab = .OodDatabaseLab~new(root)
call chk "create database", lab~createDatabase("NativeLab")
m = .OodDatabaseLabNativeModel~new(lab)
call chk "metadata", .OodDatabaseLabNativeModel~module_version == "0.2" & m~module_version == "0.2"
call chk "empty catalogue", m~names~items = 0
call chk "pending id", m~addColumn("id", "INTEGER", "0", "1")
call chk "pending name", m~addColumn("name", "TEXT", "0")
call chk "create customers", m~writeTable("customers")
call chk "customers catalogued", m~table("customers") \== .nil
call chk "PK identified", m~isKey("customers", "id")
call chk "non-key source refused", \m~beginLink("customers", "name")
call chk "non-key refusal explained", m~notice~pos("PRIMARY KEY") > 0
call chk "source selected", m~beginLink("customers", "id")
call chk "source cancelled", m~cancelLink & m~source == .nil
m~newTable
call chk "sales id", m~addColumn("id", "INTEGER", "0", "1")
call chk "sales created", m~writeTable("sales")
m~newTable
call chk "junction column 1", m~addColumn("customers_id", "INTEGER", "0")
call chk "junction column 2", m~addColumn("sales_id", "INTEGER", "0")
call chk "junction created", m~writeTable("customers_sales")
call chk "no junction without FKs", \m~junction("customers_sales")
call chk "first source", m~beginLink("customers", "id")
call chk "first FK saved", m~finishLink("customers_sales", "customers_id")
call chk "second source", m~beginLink("sales", "id")
call chk "second FK saved", m~finishLink("customers_sales", "sales_id")
call chk "two FKs catalogued", m~links~items = 2
call chk "junction recognised", m~junction("customers_sales")
call chk "link state cleared", m~source == .nil
native = .OodDbNativeLayout~new
call chk "layout metadata", native~module_version == "0.2"
call chk "all interactive controls mapped", native~boxes~items = 24
call chk "native control rectangles do not overlap", native~overlapCount = 0
surface = native~rect(160)
relations = native~rect(165)
call chk "graph and relationships list separated", surface[2] + surface[4] <= relations[2]
boxes = m~layout(570)
call chk "three native boxes", boxes~items = 3
firstBox = boxes[1]
hit = m~hitAt(firstBox["x"] + 8, firstBox["y"] + 38, 570)
call chk "column hit resolves", hit \== .nil & hit[1] == "COLUMN"
again = m~layout(570)
againFirst = again[1]
call chk "deterministic x", againFirst["x"] == firstBox["x"]
call chk "database reopens", lab~openDatabase("NativeLab")
call chk "FKs persisted on disk", lab~graphLines~pos("FK" || "09"x || "customers_sales") > 0
call chk "refresh works", m~refresh & m~links~items = 2
call chk "edit table columns loaded", m~selectTable("customers_sales") = 2
call chk "protected FK rebuild refused", \m~writeTable("customers_sales", .true)
say "NATIVE DATABASE LAB:" checks - failures "of" checks "PASS"
exit failures <> 0
chk:
  use arg label, ok
  checks += 1
  if \ok then do
    say "FAIL" label
    failures += 1
  end
  return
::requires "OodDatabaseLabNativeModel.cls"
