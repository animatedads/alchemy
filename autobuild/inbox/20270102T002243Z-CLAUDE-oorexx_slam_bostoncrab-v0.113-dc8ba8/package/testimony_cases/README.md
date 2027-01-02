# Testimony cases

Each folder is the bank case with one thing changed. `expect.txt` lists the verdict each proposition must get. Only the record and the added witness differ between cases; the three statements are the same.

- main: as given, with the arrest record (Liam arrested outside the bank, 3:20).
- a: no record. Testimony only. Until v0.86 Liam at the supermarket was NO; it is CANNOT TELL since v0.87, which reads Emma's "I do not understand how Liam could have robbed a bank at 3:15 pm. He was standing next to me." Her statement about Liam alone is not discounted: the PARTIALITY policy covers Noah, whom she is related to.
- b: the record puts Liam outside the supermarket instead. Liam's own account is then the impeached one.
- c: adds a witness with no stake (Sara, who works at the bank) who saw Noah there at 3:15.
- d: the record names Noah, not Liam.

Run: `sh testimony_cases/run.sh`
