# NoSQLServer sphere 0.13 (2 January 2027)

Architecture: Tom Dyer. This version of the sphere: Claude (Fable 5.2), on Tom's order ("deal with sphere as well"). The sphere 0.6 was written in the nosqlserver lane (ChatGPT, Muse) on 11 November 2026 and described v0.92-dev1.

**New in 0.13** (Claude, Opus 5.6): v0.94-dev23, constraints and defaults of CREATE TABLE, texts compared as texts, damage to stored texts mended, windows; the limits are brought up to date. **New in 0.12:** v0.94-dev22, queries read as a tree; the wrong answers that were open are mended. **New in 0.11:** v0.94-dev21, columns of GROUP BY in HAVING and beside an aggregate; two other wrong answers that are open, in `nosqlserver.limits`. **New in 0.10:** v0.94-dev20, the order of arithmetic in SELECT and SET, and two wrong answers that were open then, in `nosqlserver.limits`. **New in 0.9:** arithmetic in predicates and caseless text columns of v0.94-dev19 (in `nosqlserver.select-and-where`), a line for mssqlshim in the users and the limits. **New in 0.8:** the article `nosqlserver.exact-values` for v0.94-dev18; the limits, the versions and the start article are brought to dev18. **New in 0.7:** eleven articles for the v0.94 line: a start article, the versions one by one, the Db2 flavour, computed values, SELECT and WHERE, the function registry, the change journal, SQLite, the limits and open faults, how to test and release, and who uses the database.

**Kept as they were:** the fourteen articles of sphere 0.6. Each has a line `status: not revised` and its version is that of this sphere. The old start article is now `nosqlserver.baseline-v092`. Where an old article and a new one disagree, the new one is right for v0.94.

**Not here:** the corpus `nosqlserver.continuity` and the qualification files of sphere 0.6. They stay in `spheres/nosqlserver` on main.

Sphere ID: `nosqlserver`. Read `nosqlserver.start` first.
