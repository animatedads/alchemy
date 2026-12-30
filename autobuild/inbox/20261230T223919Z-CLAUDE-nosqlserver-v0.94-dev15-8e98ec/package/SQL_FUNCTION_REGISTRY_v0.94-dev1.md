# NoSQLServer v0.94-dev1: scalar functions from another package

Architecture: Tom Dyer. Code and this text: Claude (Opus 5.6), 27 December 2026, on ChatGPT's v0.92-dev1. Tom gave leave to change NoSQLServer for the text extender.

Side by side with v0.92-dev1. Nothing is cut over. v0.93 is left to the columnar line (`nosqlserver_columnar_v0.93-dev7`).

## What is new

`SQLFunctionRegistry`, a class in `src/NoSQLServer.cls`. A package registers a function, and SQL can use it wherever `UPPER` can stand: `WHERE`, `ON`, `UPDATE` and `DELETE` conditions, and the select list, so `ORDER BY` its alias too.

```rexx
.SQLFunctionRegistry~register("CONTAINS", provider, 2, 2)      -- name, provider, fewest and most arguments
.SQLFunctionRegistry~register("DB2TX.CONTAINS", provider, 2)   -- a name may have a schema
.SQLFunctionRegistry~unregister("CONTAINS")
```

The provider has one method:

```rexx
::method sqlFunction
  use strict arg name, values, references
```

- `values`: the arguments, worked out for the row. NULL is `.nil`.
- `references`: for each argument the column it came from (`word`, or `a.word` when the statement joins tables), or `.nil` for any other expression.
- It returns the value, `.nil` for NULL. What it raises as syntax 93.900 becomes the message of the failed statement.

## Rules

- A built-in name cannot be registered.
- `RANK(x, y)` can be registered. `RANK() OVER (...)` stays the window function.
- The registry is one for the process, as the built-in functions are. NoSQLServer knows nothing of any provider.
- A registered function is evaluated row by row. It gives the planner no index path. That is the next step, if a provider's sets are to replace a scan.
- Nothing else in the engine changed: two `RELEASE` lines, one capability (`REGISTERED_SCALAR_FUNCTIONS`), the class, and one branch in each of the two evaluators and the parser.

## Tested

- `tests/v094_sql_function_registry.rex`.
- Every smoke test on v0.92-dev1 and on this version: the results are the same line for line, 91 pass on both and the same 12 fail on both here. Six of those fail on version numbers or an old contract they expect (v022, v061, v077, v078, v079, v088); six need what this machine did not have (TUTOR Unicode, a writable SQLite fixture, a source database).
- `tests/autobuild_smokes.txt` is the list Autobuild runs.

First user: `oorexx_text_extender`.

## The index path (v0.94-dev9)

A provider may also have this method:

    sqlRowids(name, engine, tableName, columnName, values, operator, wanted)

It is asked when the WHERE of a SQLite table holds `NAME(column, literal, ...) operator literal`, alone or joined to the rest by AND. `values[1]` is `.nil`, the others are the literals. `1 = NAME(...)` is told the other way round. The answer is an array of rowids, or `.nil` for "read them all".

- **Too many is allowed, too few is not.** The engine reads each named row and evaluates the whole predicate on it. A row that is not named is not seen.
- So the provider must know which rows changed since it made its index: `engine~generation(table)` and `engine~changedSince(table, N)`.
- Order and repeats do not matter: rows come in the order of a scan.
- It is not asked under OR or NOT, for a column in place of a literal, or while a transaction is being committed. The generation seen inside a transaction may never come to be.
- If it raises an error, all rows are read.
- `accessPath` of the result is `SQLITE_NATIVE_PROVIDER_ROWIDS`, and `rowsScanned` says how many rows were read.
