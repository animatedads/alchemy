/* makeapp.rex: one .rxa as an Android app of its own: its own name, icon and data, started at once
   in native views.  Its user never meets ooRexx (Tom Dyer, 1 January 2027).
   usage: rexx makeapp.rex APP.rxa OUT.apk PACKAGE CODE ICON.png [PERMISSIONS] [UNSIGNED] [NAME ...]
     PACKAGE      as com.rasenfalcon.notnotes: small letters, digits and dots.  It is the app's
                  identity for ever: another package is another app, with data of its own
     CODE         a whole number, higher with every version that is given out
     ICON.png     square, 432 by 432 or more
     PERMISSIONS  words joined by commas, or "none": INTERNET VIBRATE FILES CONTACTS LOCATION CAMERA
                  (only what the program uses: each is shown to the person who installs it)
     UNSIGNED     the word itself: the .apk is then not signed; tools/signing.md says how its owner does it
     NAME         what stands under the icon; else the Name of the .rxa
   The version people see is the Version of the .rxa.
   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6).                                */
parse arg rxa out package code icon permissions rest
if permissions == "" then permissions = "none"
unsigned = (rest~word(1)~upper == "UNSIGNED")
if unsigned then rest = rest~subWord(2)
say "makeapp:" rxa "->" out
if \SysFileExists(rxa) then call stop "there is no" rxa
if \SysFileExists(icon) then call stop "there is no icon" icon
if \code~datatype("W") then call stop "the code must be a whole number, not" code
if code < 1 then call stop "the code begins at 1"
if package~verify("abcdefghijklmnopqrstuvwxyz0123456789.") > 0 | package~pos(".") == 0 | package~left(1) == "." | package~right(1) == "." then call stop "not a package name:" package
if package == "com.rasenfalcon.oorexx" then call stop "that is the ooRexx app itself"
here = filespec("location", .context~package~name)
work = SysTempFileName("/tmp/makeapp?????")
address system "mkdir -p" quoted(work"/res/drawable-nodpi") "&& cp" quoted(rxa) quoted(work"/app.rxa") "&& cp" quoted(icon) quoted(work"/res/drawable-nodpi/icon.png")
if rc \= 0 then call stop "the work folder could not be filled"
keys = .directory~new
lines = .array~new
address system "unzip -p" quoted(rxa) "RXA-INF/MANIFEST" with output using (lines)
do line over lines
  parse var line key ":" value
  keys[key~strip~upper] = value~strip
end
if keys["RXA-VERSION"] \== "1" then call stop "not an .rxa application:" rxa
if keys["WINDOWS-NAMES"] \== .nil then if keys["WINDOWS-NAMES"]~upper == "YES" then call stop "an .rxa with Windows-Names is not done yet"
name = rest~strip
if name == "" then name = keys["NAME"]
version = keys["VERSION"]
if version == .nil then version = code
known = .directory~new
known["INTERNET"] = .array~of("INTERNET")
known["VIBRATE"] = .array~of("VIBRATE")
known["CAMERA"] = .array~of("CAMERA")
known["CONTACTS"] = .array~of("READ_CONTACTS")
known["LOCATION"] = .array~of("ACCESS_COARSE_LOCATION", "ACCESS_FINE_LOCATION")
known["FILES"] = .array~of("MANAGE_EXTERNAL_STORAGE", "READ_EXTERNAL_STORAGE 29", "WRITE_EXTERNAL_STORAGE 29")
asked = ""
if permissions~upper \== "NONE" then do word over permissions~upper~makeArray(",")
  if known[word] == .nil then call stop "no permission is called" word
  do one over known[word]
    parse var one one most
    if most \== "" then most = ' android:maxSdkVersion="'most'"'
    asked = asked || '    <uses-permission android:name="android.permission.'one'"'most' />' || "0A"x
  end
end
if asked~pos("LOCATION") > 0 then asked = asked || '    <uses-feature android:name="android.hardware.location" android:required="false" />' || "0A"x
if asked~pos("CAMERA") > 0 then asked = asked || '    <uses-feature android:name="android.hardware.camera" android:required="false" />' || "0A"x ||,
  '    <uses-feature android:name="android.hardware.camera.autofocus" android:required="false" />' || "0A"x
legacy = ""
if asked~pos("EXTERNAL_STORAGE") > 0 then legacy = ' android:requestLegacyExternalStorage="true"'
m = .stream~new(work"/AndroidManifest.xml")
m~open("write replace")
m~lineout('<?xml version="1.0" encoding="utf-8"?>')
m~lineout('<manifest xmlns:android="http://schemas.android.com/apk/res/android" package="'package'"')
m~lineout('    android:versionCode="'code'" android:versionName="'escaped(version)'">')
m~lineout('    <uses-sdk android:minSdkVersion="28" android:targetSdkVersion="34" />')
m~charout(asked)
/* allowBackup off: what the program keeps is not copied to the person's Google account unasked */
m~lineout('    <application android:label="'escaped(name)'" android:icon="@drawable/icon" android:allowBackup="false"')
m~lineout('        android:extractNativeLibs="true"'legacy' android:theme="@android:style/Theme.DeviceDefault.Light.NoActionBar">')
m~lineout('        <meta-data android:name="com.rasenfalcon.oorexx.ALONE" android:value="true" />')
m~lineout('        <activity android:name="com.rasenfalcon.oorexx.MainActivity" android:exported="true" android:launchMode="singleTask"')
m~lineout('            android:configChanges="orientation|screenSize|screenLayout|keyboardHidden" android:windowSoftInputMode="adjustResize">')
m~lineout('            <intent-filter>')
m~lineout('                <action android:name="android.intent.action.MAIN" />')
m~lineout('                <category android:name="android.intent.category.LAUNCHER" />')
m~lineout('            </intent-filter>')
m~lineout('        </activity>')
m~lineout('        <provider android:name="com.rasenfalcon.oorexx.HandedFiles" android:authorities="'package'.handed"')
m~lineout('            android:exported="false" android:grantUriPermissions="true" />')
m~lineout('    </application>')
m~lineout('</manifest>')
m~close
say "makeapp:" name version "code" code "package" package "permissions" permissions
flag = ""
if unsigned then flag = "UNSIGNED=1"
address system flag "APPDIR="quoted(work) "bash" quoted(here"build-apk.sh") quoted(out)
bad = (rc \= 0)
address system "rm -rf" quoted(work)
if bad | \SysFileExists(out) then call stop "the app was not built"
say "makeapp: done," out
exit 0

stop:
  say "makeapp: STOPPED:" arg(1)
  exit 1
::routine quoted
  return "'" || arg(1)~changeStr("'", "'\''") || "'"
::routine escaped
  return arg(1)~string~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr('"', "&quot;")
