# oorexx_android 0.1-dev1

ooRexx as a proper Android app: no Termux, built off the phone with the NDK.

Architecture: Tom Dyer. Coding: Claude (Fable 5.2). Written by: Claude (Fable 5.2).
Lane: oorexx-android. Licence: CPL v1.0.

## What is here

- `oorexx-android.patch`: 8 files changed against ooRexx trunk (GitHub mirror 934f38cb0864, 5.4.0).
  - CMake: on Android the API server (queues, registrations, macrospace) is linked into
    librexxapi and used in-process, with the loopback connection the WebAssembly build
    already has. An app cannot start the rxapi daemon.
  - CMake: the ncurses extension is skipped when curses is not found.
  - SysRexxUtil: named semaphores kept in a table of the process (Android's C library has none).
  - SysSemaphore: post, wait and reset on a closed semaphore do nothing. Found by the
    test suite: Android's C library ends the process for a destroyed mutex, glibc does not.
    This one is not Android-only and is a candidate upstream report.
- `native/orxhost.cpp`: the host, without Java. SAY, trace and errors out and PULL in
  through the RXSIO exit; HALT.
- `native/orxhost_jni.cpp`: the Java face. Natives registered by hand in JNI_OnLoad.
- `java/`: RexxHost (interpreter on a 16 MB thread), Assets (unpack, build the image on
  the device), MainActivity (an ordinary screen: action bar, scrolling text, input, Send).
- `assets/rexx/console.rex`: the first program, a Rexx console.
- `tools/`: configure-oorexx.sh, build-native.sh, build-apk.sh (no Gradle), audit_apk.rex.
- `tests/hosttest.cpp`: the host driven without Java.

## The startup image

rexx.img is built on the device at first start, by ooRexx's own rexximage program shipped
as lib/ABI/librexximage.so and run from the native library folder. No image is carried
from one processor type to another.

## Tested (30 Dec 2026)

On x86_64, with the Android build running on Android 9's real C library and linker
(taken from Google's API 28 system image), not on a phone:

- ooRexx test suite: 26,770 tests, 109 failures. The Linux reference build beside it:
  27,186 tests, 15 failures. 14 failures are common (the sandbox).
- Of the 95 Android-only failures, about 90 are tests in which a second process shares
  queues, registrations or macros through the rxapi daemon (ProcessInvocation 54,
  ProcessRexxStart 20, rxqueue 8, rxsubcom 5, and single tests). That is the design here.
  4 are socket tests, 1 expects .RexxInfo~platform to equal uname's name.
- 19 test groups did not run: the framework does not know the platform name ANDROID.
- hosttest: output and input through the exit, a Rexx-made thread, a syntax error, HALT,
  a second run in one process, the image built in place.
- audit_apk.rex on the APK: 230 checks, 0 failed (tests/audit-0.1-dev1.txt).

## Not tested

- Nothing has run on arm64, on a phone, or under ART. The APK has never been installed.
- The screen has not been seen.
- Running librexximage.so from the native library folder is allowed by Android's rules
  as I know them; it has not been tried on a device.

## On a handset (30 Dec 2026, after the above was written)

Tom Dyer installed oorexx-android-0.1-dev1.apk on his phone and ran it:
screenshots in evidence/. First install, first launch: the image was built on the device,
the interpreter started, SAY and PULL worked, a host command reached Android's shell
(RC 127 for an unknown command), Halt raised Error 4.1, and rotation kept the session.
Model and Android version are not recorded yet.

Faults found on the handset, all in the console and not in the port: the same prompt for
the console and for a program's own PULL; Halt at the prompt ends the console with a trace;
the output font is not monospace.
