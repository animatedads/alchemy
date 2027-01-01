# Your own key for an app

Architecture: Tom Dyer. Coding and written by: Claude (Opus 5.6), 1 January 2027.

Android knows an app by its package name and its key. An update installs only over an app signed
with the same key. The key is made and kept on its owner's machine; it is never in this package.

    rexx tools/makeapp.rex notNotes.rxa notNotes-unsigned.apk com.rasenfalcon.notnotes 3 icon.png INTERNET UNSIGNED
    bash tools/sign.sh notNotes-unsigned.apk notNotes.apk

The first run of sign.sh makes the key (RSA 4096, 30 years) in ~/rasenfalcon-apps.p12 and asks for a
new password. Every later run asks for that password. apksigner.jar must lie beside sign.sh.

- Keep a copy of the key file and the password apart from that machine. Lost, no update is possible.
- An app signed with the test key cannot be updated by one signed with yours: take the first off the
  phone, and with it go the data it kept. So change the key before anybody keeps real work in the app.
- A later version needs a higher CODE, or Android refuses it.
