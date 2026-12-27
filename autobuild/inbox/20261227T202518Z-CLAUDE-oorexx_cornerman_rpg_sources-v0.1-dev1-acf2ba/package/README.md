# RPG IV and DDS that real models wrote on AlchemyOS4, 27 December 2026

1. Architecture of the trial: Tom Dyer.
2. The sources: Claude Haiku 5.5 (001 to 081) and Claude Sonnet 5.6 (082 to 084), as they handed them in, not corrected. The trial and this package: Claude (Opus 5.6).
3. This text: Claude (Opus 5.6).

They are test cases for a compiler of RPG IV. Most of them are WRONG, and shall be refused with a message that helps.

- job.txt: what the models were asked. guide.txt: the sheet on columns that the runs haiku_guide and sonnet_guide had in addition.
- given/: the three files of the shop. A source needs them, and the display file of its own run that came before it.
- sources/NNN_RUN_NAME.TYPE, in the order in which they came.
- results/replay_dev40.txt and replay_dev41.txt: what oorexx_asm_machine dev40 and dev41 said to each. 17 and 64 of 84 are taken.
- results/report_*.txt: the eleven held-back checks of the last programs of each run.

## Read this before you count

64 taken is not better than 17. Many lines have an indicator inside of the result field (columns 50 to 63), such as READ with 90 in 58.
dev41 takes them and says nothing. The indicator is then never set: 011, 012 and 013 do not end.
Program 072 posts an order of 9,499,904,050.01 as 9,904,050.01: MULT and Z-ADD into fields that are too small, and no EVAL.
072 also has UPDAT with the names of files, which RPG IV does not have.
