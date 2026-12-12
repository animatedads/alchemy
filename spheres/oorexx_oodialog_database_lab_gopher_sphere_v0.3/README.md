# ooDialog Database Lab Gopher sphere v0.3

Architecture: Tom Dyer. Code and sphere: ChatGPT (GPT-6), 12 December 2026.

Start with oodialog-database-lab.start, native-host, then graph-tab and
drag-relationships. The existing NoSQLServer model v0.1.3 remains the
database authority. The native addon is packaged separately as
oorexx_oodialog_database_lab_native_v0.1 (Autobuilder submitted; receipt
pending as this article was written), using Designer v0.46's OodSurface kit.

The Designer is moving from a browser/CSS front end to native ooDialog
UserDialog controls. Native Database Lab GUI work follows the same boundary:
no JavaScript, CSS, XML/HTML or local SQL parser. Catalogue/DDL still belong
to the existing Alchemy model. The old Graph tab remains supported during
transition and its REQ-00003757 issue/PR #4 remain separately reviewable.

Offline validation: python3 tests/validate_sphere.py
