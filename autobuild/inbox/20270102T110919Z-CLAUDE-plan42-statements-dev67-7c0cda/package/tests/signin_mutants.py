#!/usr/bin/env python3
"""signin_mutants.py -- the derived test of the log on finds a broken guard.

    python3 tests/signin_mutants.py APPFOLDER     (derived from examples/guarded_shop.p42)

Each guard of signin.py and app.py is broken in turn, in a copy; test_signin.py must fail
each time.  A test that passes with a broken guard would prove nothing.
Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 1 Jan 2027."""
import os, shutil, subprocess, sys, tempfile

BROKEN = [
    ('signin.py', "if self._mine(number, thing)]", "]"),
    ('signin.py', "if not self._mine(number, thing):", "if False:"),
    ('signin.py', "raise NotAllowed(\"a \" + self._who.role + \" may not", "return (\"a \" + self._who.role + \" may not"),
    ('signin.py', "if getattr(thing, 'closed', ''):", "if False:"),
    ('signin.py', "values[whose[4]] != self._who.number", "False"),
    ('signin.py', "above.get(values[place])", "pass"),
    ('signin.py', "if now and getattr(thing, field) != value:", "if False:"),
    ('signin.py', "if wrong >= TRIES:", "if False:"),
    ('signin.py', "if not right or waits or", "if not right or"),
    ('signin.py', "if not right or waits or not row[8] or", "if waits or not row[8] or"),
    ('signin.py', "with together(store):", "if True:"),
    ('signin.py', "self.db.run(\"DELETE FROM signin_session WHERE name = ?\", (name,))", "pass"),
    ('signin.py', "return self.directory.right(name, password) and row is not None", "return row is not None"),
    ('signin.py', "(self._mark(secret), name, at, at)", "(secret, name, at, at)"),
    ('signin.py', "or row[2] < text_of(at - datetime.timedelta(minutes=IDLE))", "or False"),
    ('signin.py', "if (row[1] < text_of(at - datetime.timedelta(hours=WHOLE))", "if (False"),
    ('app.py', "if person is None:", "if False:"),
    ('app.py', "HttpOnly; ", ""),
    ('app.py', "if not secrets.compare_digest(form.get('token', '').encode('utf-8'), token.encode('utf-8')):", "if False:"),
    ('app.py', "if environ.get('HTTP_SEC_FETCH_SITE', 'same-origin') not in ('same-origin', 'none'):", "if False:"),
    ('app.py', "if seen[entry[1]].may('see')]", "]"),
    ('app.py', "accounts.log_off(accounts.log_on(person.name, form.get('now', '')))", "pass"),
]


def main(folder):
    lived = []
    for name, whole, broken in BROKEN:
        copy = os.path.join(tempfile.mkdtemp(), 'app')
        shutil.copytree(folder, copy)
        path = os.path.join(copy, name)
        text = open(path, encoding='utf-8').read()
        if whole not in text:
            lived.append(name + " has no longer: " + whole)
        else:
            open(path, 'w', encoding='utf-8').write(text.replace(whole, broken))
            r = subprocess.run([sys.executable, '-B', 'test_signin.py'], cwd=copy, capture_output=True, text=True)
            if r.returncode == 0:
                lived.append(whole)
        shutil.rmtree(os.path.dirname(copy))
    for one in lived:
        print("NOT FOUND", one)
    print("%d broken guards, %d not found" % (len(BROKEN), len(lived)))
    return 1 if lived else 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1]))
