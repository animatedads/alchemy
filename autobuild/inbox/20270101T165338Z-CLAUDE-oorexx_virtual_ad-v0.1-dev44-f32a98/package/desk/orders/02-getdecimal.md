# Order 2: GetDecimal and GetDateTime (dev28)

**Why:** `SqlDataReader.GetDecimal` and `GetDateTime` are refused by name today. Nearly every business program uses them. The .NET processor has both types since its dev10 and dev11.

**Kit:** `src/AdSqlNet.cls` (class with `n_getString`, `n_getInt32`; the class method `valueOf`), package `oorexx_asm_machine_dotnet_v0.1-dev13` (`CilDecimal.cls`, `CilDateTime.cls`), `tests/test_sqlnet.rex`.
The C# compiler `/tmp/nu/csc2.sh` makes a new program. **If it is not there, leave this order out, write that in the report, and go on with order 3.**

## Do this

1. Read in the .NET package: the head of `CilDecimal.cls`, the head of `CilDateTime.cls`, and in `CilEnvironment.cls` the lines about `box valuetype System.Decimal` and `box valuetype System.DateTime`. You look for one thing: how a value of these types is made from Rexx, and how it is put in a box.
   In `CilDecimals` the method `value(d)` makes the struct from a `CilDecimal`. In `CilDates` look for the same.
2. In `AdSqlNet.cls`, class method `valueOf`: today it answers `.AdNetValue~new("System.Decimal", x)` for DECIMAL and MONEY, and `.AdNetValue~new("System.DateTime", ...)` for DATETIME, DATETIME2, DATE. Keep these objects. Give them the original text of the server too (a new attribute `source`), because the text that is shown has the form of a culture.
3. Add beside `n_getInt32`: `n_getDecimal` and `n_getDateTime`. They call the same check as `typed` (wrong type: InvalidCastException; NULL: SqlNullValueException), and answer the struct of the processor, made from `source`.
4. A cast `(decimal)reader["Amount"]` is an `unbox.any` on an AdNetValue. Look how the cast to `int` works for an AdNetBox. If the same way works for these two types with under 30 lines, do it. If not, leave the cast refused as it is now.
5. `GetGuid` stays refused.
6. Write `programs/source/money.cs`: connection text and name are the arguments. It reads `SELECT p.Amount, p.Paid FROM Pay p JOIN Staff s ON s.Id = p.Id WHERE s.Name = @n` (if the server does not take the JOIN, read the Id first; tables in `models/payroll.sql`), adds the amounts as `decimal`, prints each and the total, and prints `DBNull` when Paid is NULL (priya). One wrong call at the end: `GetDecimal` on a text column inside `try`, and the message of the exception. Compile: `sh /tmp/nu/csc2.sh programs/money.exe programs/source/money.cs`.
7. If the real .NET is there (`/tmp/wit`, `/tmp/nu/root/dotnet`; see `tests/witness/README.md`), run `money.exe` there against Ganger too, and keep its output in `tests/witness/money.real.txt`. The two outputs must be equal. If they differ, Microsoft's output is right.

## Test: add to tests/test_sqlnet.rex

- the output of money.exe for ann and for priya, line for line
- 0.10 + 0.20 gives 0.30, and the scale stays: 2100.00 is not 2100
- GetDecimal on a text column: InvalidCastException
- GetDecimal on NULL: SqlNullValueException
- GetDateTime of the first row, year, month and day

## Planted faults, three

1. `n_getDecimal` reads the shown text in place of `source`
2. the check for the type is left out
3. NULL gives 0

## Finished when

README: the line that begins "`GetDecimal`, `GetDateTime`, `GetGuid` and a cast to these types are refused by name" is true again. The article ad.sqlnet says the same: write `desk/articles/ad.sqlnet.txt` anew, from the .json of the last sphere (form: `desk/articles/README.md`). PASS and sphere.
