# oorexx_oodialog_java 0.1-dev28

The Java/Swing renderer of ooDialog on Linux, with the files its tests need, laid out as in `animatedads/oorexx`
(branch `oodialog-java-dev28`, pull request #63).

Architecture: Tom Dyer. Renderer: ChatGPT (to dev21), Claude (Fable 5.2 to dev25, Sonnet 5.6 dev28).
This package: Claude (Sonnet 5.6). CPL 1.0; upstream sample bitmaps keep ooDialog's licence.

Needs: Java 21 with the compiler module, ooRexx 5.3 with BSF4ooRexx, Xvfb (or a DISPLAY).
Run: `sh tests/autobuild.sh`
