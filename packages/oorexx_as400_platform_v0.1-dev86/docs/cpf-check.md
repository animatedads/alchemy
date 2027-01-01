# The message numbers, checked

Architecture: Tom Dyer. Check and this table: Claude (Sonnet 5.6), 31 December 2026.

The most used numbers, looked up with web searches and IBM command pages. Meanings are in our words. Nothing was checked on a real IBM i. "Third-party" and "midrange.com" are weaker than an IBM page. "Not found" means unproven either way; those numbers are unchanged.

| Number | What it means | Where we raise it | Verdict |
|---|---|---|---|
| CPD0044 | a positional value stands after a keyword | Commands | right for that; doubtful for too many positional values (midrange.com) |
| CPD0071 | - | Commands, NetworkCommands, Office | not found in two searches |
| CPD0084 | - | Cics, Commands, Core, Crypto, Everyday, Ifs, JobStream, Locks, Mq, Network, NetworkCommands, Objects, Office, PowerHa, Source, Types | not found in two searches |
| CPF0001 | errors were found on a command | Emulator, Job, Pli | right (IBM docs) |
| CPF1002 | an object cannot be allocated | Locks, Services | right (midrange.com) |
| CPF1015 | a data area is not found | - | wrong, fixed in dev66 where it was used for a bad length, type or value: now CPF1047, CPF1008, CPF1138, CPF1155, CPF1026 (IBM command lists) |
| CPF1059 | - | System | not found in one search |
| CPF1089 | the substring of a data area is not valid | Objects | right; the "no character data area" case is now CPF1087 (IBM command list) |
| CPF1317 | - | Commands | not found in one search |
| CPF2105 | an object of that type is not found | Commands, Everyday | right (IBM command list); doubtful where we say it belongs to the system |
| CPF2110 | a library is not found | Commands, Everyday, Job, Services, Session | right for not found (IBM command list); doubtful where we say the library belongs to the system |
| CPF2132 | the name is there already | Commands, Everyday | right for a taken name (IBM command list); doubtful for "cannot be renamed here" |
| CPF2215 | - | Commands | not found in two searches |
| CPF2292 | - | Commands, Services | not found in two searches |
| CPF2419 | - | Objects | not found in one search |
| CPF2422 | - | Commands, System | not found in one search |
| CPF2702 | - | Commands, NetworkCommands, PowerHa | not found in one search |
| CPF2817 | - | Commands | not found in two searches |
| CPF3202 | a file is in use | Locks, Services | right (third-party list) |
| CPF3203 | an object for a file cannot be allocated | Services | wrong, fixed in dev66 where it meant the wrong kind of file: now CPF3210, file not of the correct type (IBM support) |
| CPF3283 | a saved level identifier differs on restore | Save | doubtful: we raise it for a file of another kind with that name (midrange.com) |
| CPF3782 | - | Commands, Save, System | not found in two searches |
| CPF5009 | a duplicate record key | Commands, Database, Services | right (midrange.com job log) |
| CPF5027 | a record is in use by another job | Job, Locks | right (IBM docs) |
| CPF5035 | data could not be mapped | Commands, Database, Ftp, Logical | right (IBM support) |
| CPF5813 | - | Journal, Objects, PowerHa, System | not found in two searches |
| CPF7302 | a file was not created | Commands, Database, Logical, Printer, System | right (IBM support) |
| CPF9506 | - | Apis, Objects | not found in one search |
| CPF9801 | an object is not found | Commands, Job, Logical, Services | right (IBM support) |
| CPF9802 | not authorised to the object | Cics, Core, Services | right (IBM list) |
| CPF9810 | a library is not found | Apis, Services | right (IBM support) |
| CPF9815 | - | Commands, Ftp, Ifs, JobStream, Source | not found in two searches |
| CPFA09C | not authorised to the object | Ifs, Pase | right (third-party list) |
| CPFA0A0 | the object is there already | Ifs | right (midrange.com job log) |
| CPFA0A2 | - | Ifs | not found in two searches |
| CPFA0A9 | a stream file or directory is not found | Ifs | right (IBM support) |
| CPFA0D4 | a file system error, with an error number | Ifs | doubtful: we raise it for a file not opened for reading or writing (IBM support) |
| CPFA0D5 | - | Ifs | not found in one search |
| MCH0802 | the number of parameters does not match | Commands, Emulator, Pli, Text | right (midrange.com) |
| MCH1202 | decimal data error | Emulator, Pli | right (IBM support) |
