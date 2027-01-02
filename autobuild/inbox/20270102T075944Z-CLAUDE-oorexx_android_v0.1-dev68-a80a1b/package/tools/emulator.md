# The app in Google's Android emulator

Done on 1 January 2027 on a Linux machine with 2 processors, 7 GB and no /dev/kvm.
Coding: Claude (Opus 5.6).  From https://dl.google.com/android/repository/ :

    emulator-linux_x64-16970787.zip
    platform-tools_r37.0.4-linux.zip
    sys-img/android/x86_64-30_r11.zip      (Android 11; sha1 5e4de3946d46f88856c35efcc4d797b381456347)

Unpack the first two into `sdk/`, the third into `sdk/system-images/android-30/default/`.
Write `avd/phone.ini` (path=, target=android-30) and `avd/phone.avd/config.ini`
(hw.cpu.arch=x86_64, abi.type=x86_64, hw.lcd 720 by 1480 at 280, hw.ramSize=2048,
image.sysdir.1=system-images/android-30/default/x86_64/).  Then:

    export ANDROID_SDK_ROOT=$PWD/sdk ANDROID_AVD_HOME=$PWD/avd ANDROID_I_WANT_MY_TCG=yes
    sdk/emulator/emulator -avd phone -no-window -no-audio -no-boot-anim -no-snapshot -accel off -memory 3584 -gpu swiftshader_indirect

- Without ANDROID_I_WANT_MY_TCG=yes it refuses to start where there is no hardware acceleration.
- `adb devices` answers after a minute; Android is up when `getprop sys.boot_completed` is 1:
  about five minutes.  Everything is slow: a check with short waits can fail for that alone.
- `adb install --no-incremental -r APK`; `settings put global hide_error_dialogs 1`.
- An application: put NAME.rxa where the app can read it (`adb root` works on this image), then
  `am start -a android.intent.action.VIEW -d file://... -n com.rasenfalcon.oorexx/.MainActivity`.
- The screen: `adb exec-out screencap -p`.  The controls and their places: `uiautomator dump`.
- The checks in tests/ run inside the app when they are put into files/rexx and called from the
  console.  Those that use `test.answer`, `test.root` or `view.get ... rule.*` need the stand-in.
