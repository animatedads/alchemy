/* Plan42SignIn.cls -- the log on, the accounts and the scope of a list, for python3.
 *
 * Written once: the text of these modules is the same for every app.  What
 * differs, who may do what, is in scope.py, derived from the statements.
 *   @NAME@          put in by the emitter
 *   #IF signed      lines only for an app with a log on
 *   #ELSE  #END
 *
 * Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 1 Jan 2027.
 */
::class P42SignIn public

/* the lines of a module, with the words of this app put in */
::method text class
  use arg name, signed, words
  out = .array~new
  take = .true
  do line over .resources[name~upper]
    select
      when line == "#IF signed" then take = signed
      when line == "#ELSE" then take = \take
      when line == "#END" then take = .true
      when \take then nop
      otherwise do
        put = .false
        do key over words~allIndexes
          value = words[key]
          if value~isA(.array) then do
            if line == "@"key"@" then do
              out~appendAll(value)
              put = .true
            end
          end
          else line = line~changestr("@"key"@", value)
        end
        if \put then out~append(line)
      end
    end
  end
  return out

::resource SIGNIN_PY
"""Package @PACKAGE@: who a person is, and what that person may see and do.

@HEADER@

Written once for the whole package; no page and no list has a check of its own.
  Accounts   the names, the roles and the passwords (a slow hash, never the password)
  LdapCheck  the password is checked by a directory; role and link are kept here
  Scoped     a list as one person may use it: what is not granted is refused
The rules themselves are in scope.py.

Accounts are made at the machine of the app:
  python3 signin.py add NAME ROLE [NUMBER]   NUMBER: which @EXAMPLE@ this account is
  python3 signin.py list
  python3 signin.py password NAME            a new password; every session ends
  python3 signin.py off NAME                 the account is shut
  python3 signin.py on NAME
"""
import datetime
import hashlib
import os
import secrets
import sys

from database import Database, together
from rule_broken import RuleBroken
from scope import ACCOUNTS_IN, NAMED_BY, PEOPLE, ROLES, RULES, SIGN_UP

PATH = "@PLACE@.db"
ROUNDS = 600000          # of PBKDF2 with SHA-256; an older, lower number is raised at the next log on
SHORTEST = 12            # letters of a password
LONGEST = 200
TRIES = 5                # wrong passwords in a row, then the account waits
WAIT = 15                # minutes of that wait
IDLE = 30                # minutes without a click, then the session ends
WHOLE = 12               # hours, then the session ends in any case
NOT_RIGHT = ("The name or the password is not right. After " + str(TRIES) + " wrong tries an account waits "
             + str(WAIT) + " minutes.")


class NotAllowed(RuleBroken):
    """This person may not do this."""


class Person:
    """Who is using the app. number= which @EXAMPLE@ it is, for an account of one."""

    def __init__(self, name, role, number=None):
        self.name = name
        self.role = role
        self.number = number


def now():
    return datetime.datetime.now()


def text_of(moment):
    return moment.strftime('%Y-%m-%d %H:%M:%S')


def hashed(password, salt, rounds):
    return hashlib.pbkdf2_hmac('sha256', password.encode('utf-8'), bytes.fromhex(salt), rounds).hex()


class LdapCheck:
    """The password is right when the directory lets the person in with it.
    LDAP_URL  ldaps://directory.example   (or ldap://, then STARTTLS is asked for and must be given)
    LDAP_DN   uid={},ou=people,dc=example   ({} is the name)"""

    def __init__(self, url=None, pattern=None):
        self.url = url or os.environ.get('LDAP_URL', '')
        self.pattern = pattern or os.environ.get('LDAP_DN', '')

    def right(self, name, password):
        if not self.url or '{}' not in self.pattern:
            raise RuleBroken("No directory is set: LDAP_URL and LDAP_DN are needed.")
        # a directory takes an empty password for a visitor and says yes
        if not password:
            return False
        import ssl
        try:
            import ldap3
        except ImportError:
            raise RuleBroken("This machine has no ldap3: pip install ldap3")
        from ldap3.utils.dn import escape_rdn
        # ldap3 by itself believes any certificate
        server = ldap3.Server(self.url, connect_timeout=10, tls=ldap3.Tls(validate=ssl.CERT_REQUIRED))
        link = ldap3.Connection(server, user=self.pattern.replace('{}', escape_rdn(name)), password=password,
                                receive_timeout=10)
        try:
            link.open()
            if not self.url.lower().startswith('ldaps:') and not link.start_tls():
                raise RuleBroken("The directory offers no encrypted connection.")
            return bool(link.bind())
        except ldap3.core.exceptions.LDAPException:
            raise RuleBroken("The directory cannot be reached. Try again later.")
        finally:
            link.unbind()


class Accounts:
    """The accounts and the sessions, in the database of the app.
    lists= the lists of the app by their names: an account of a @EXAMPLE@ is shut
    when that @EXAMPLE@ is closed or gone."""

    def __init__(self, lists=None, path=PATH, on_mysql=None, directory=None, rounds=ROUNDS):
        self.lists = lists or {}
        self.db = Database.at(path, on_mysql)
        self.rounds = rounds
        self.directory = directory
        if directory is None and ACCOUNTS_IN == 'ldap':
            self.directory = LdapCheck()
        self.clock = now
        self.db.run("CREATE TABLE IF NOT EXISTS signin_account (name VARCHAR(200) NOT NULL PRIMARY KEY, "
                    "role VARCHAR(60) NOT NULL, number INTEGER, salt VARCHAR(64) NOT NULL, hash VARCHAR(64) NOT NULL, "
                    "rounds INTEGER NOT NULL, wrong INTEGER NOT NULL, wait_until VARCHAR(19) NOT NULL, is_on INTEGER NOT NULL)")
        self.db.run("CREATE TABLE IF NOT EXISTS signin_session (mark VARCHAR(64) NOT NULL PRIMARY KEY, "
                    "name VARCHAR(200) NOT NULL, began VARCHAR(19) NOT NULL, seen VARCHAR(19) NOT NULL)")

    # ---- accounts
    @staticmethod
    def plain(name):
        """Two accounts differ by more than blanks and capitals."""
        return ' '.join(str(name).split()).lower()

    def _password(self, name, password):
        if not SHORTEST <= len(password) <= LONGEST:
            raise RuleBroken("a password has from " + str(SHORTEST) + " to " + str(LONGEST) + " letters")
        if self.plain(password) == name or len(set(password)) < 4:
            raise RuleBroken("this password is too easy to guess")
        salt = secrets.token_hex(16)
        return salt, hashed(password, salt, self.rounds)

    def add(self, name, role, password='', number=None):
        name = self.plain(name)
        if not 0 < len(name) <= 200:
            raise RuleBroken("an account needs a name")
        if role not in ROLES and role not in PEOPLE:
            raise RuleBroken("there is no role " + str(role) + "; there is: " + ", ".join(list(ROLES) + list(PEOPLE)))
        if role in PEOPLE:
            if number is None:
                raise RuleBroken("which " + role + " is this account? Give the number")
            if PEOPLE[role] in self.lists:
                self.lists[PEOPLE[role]].get(number)
        else:
            number = None
        salt, mark = '', ''
        if self.directory is None:
            salt, mark = self._password(name, password)
        self.db.begin()
        try:
            if self._account(name):
                raise RuleBroken("there is an account with this name already")
            self.db.run("INSERT INTO signin_account (name, role, number, salt, hash, rounds, wrong, wait_until, is_on) "
                        "VALUES (?, ?, ?, ?, ?, ?, 0, '', 1)", (name, role, number, salt, mark, self.rounds))
        except BaseException:
            self.db.end(False)
            raise
        self.db.end(True)
        return name

    def sign_up(self, role, values, password):
        """A new person makes the @EXAMPLE@ and its account in one piece of work."""
        if role not in SIGN_UP or self.directory is not None:
            raise NotAllowed("nobody can sign up as a " + str(role))
        store = self.lists[PEOPLE[role]]
        with together(store):
            number = store.add(*values)
            return self.add(getattr(store.get(number), NAMED_BY[role]), role, password, number)

    def _account(self, name):
        return self.db.run("SELECT name, role, number, salt, hash, rounds, wrong, wait_until, is_on "
                           "FROM signin_account WHERE name = ?", (self.plain(name),)).fetchone()

    def all(self):
        return self.db.run("SELECT name, role, number, is_on FROM signin_account ORDER BY name").fetchall()

    def password(self, name, password):
        """A new password. Every session of the account ends."""
        if self.directory is not None:
            raise RuleBroken("the password is kept in the directory; change it there")
        name = self.plain(name)
        if not self._account(name):
            raise RuleBroken("there is no account " + name)
        salt, mark = self._password(name, password)
        self.db.run("UPDATE signin_account SET salt = ?, hash = ?, rounds = ?, wrong = 0, wait_until = '' WHERE name = ?",
                    (salt, mark, self.rounds, name))
        self.db.run("DELETE FROM signin_session WHERE name = ?", (name,))

    def turn(self, name, is_on):
        """Shut an account, or open it again."""
        name = self.plain(name)
        if not self._account(name):
            raise RuleBroken("there is no account " + name)
        self.db.run("UPDATE signin_account SET is_on = ? WHERE name = ?", (1 if is_on else 0, name))
        self.db.run("DELETE FROM signin_session WHERE name = ?", (name,))

    # ---- log on and off
    def _right(self, row, name, password):
        """Takes as long for a name that is not there as for a wrong password."""
        if self.directory is not None:
            return self.directory.right(name, password) and row is not None
        salt, mark, rounds = (row[3], row[4], row[5]) if row else ('00' * 16, '00' * 32, self.rounds)
        return secrets.compare_digest(hashed(password[:LONGEST + 1], salt, rounds), mark) and row is not None

    def log_on(self, name, password):
        """The secret of a new session. Every refusal says the same: nobody learns which names there are."""
        name = self.plain(name)
        at = text_of(self.clock())
        # a try is counted before the password is looked at: many tries at once count too
        self.db.begin()
        try:
            row = self._account(name)
            waits = row is not None and row[7] > at
            if row is not None and not waits:
                wrong = row[6] + 1
                until = ''
                if wrong >= TRIES:
                    until = text_of(self.clock() + datetime.timedelta(minutes=WAIT))
                    wrong = 0
                self.db.run("UPDATE signin_account SET wrong = ?, wait_until = ? WHERE name = ?", (wrong, until, name))
        except BaseException:
            self.db.end(False)
            raise
        self.db.end(True)
        right = self._right(row, name, password)
        if not right or waits or not row[8] or self._person(row) is None:
            raise NotAllowed(NOT_RIGHT)
        self.db.run("UPDATE signin_account SET wrong = 0, wait_until = '' WHERE name = ?", (name,))
        if self.directory is None and row[5] < self.rounds:
            salt = secrets.token_hex(16)
            self.db.run("UPDATE signin_account SET salt = ?, hash = ?, rounds = ? WHERE name = ?",
                        (salt, hashed(password, salt, self.rounds), self.rounds, name))
        secret = secrets.token_urlsafe(32)
        self.db.run("DELETE FROM signin_session WHERE began < ?", (text_of(self.clock() - datetime.timedelta(hours=WHOLE)),))
        self.db.run("INSERT INTO signin_session (mark, name, began, seen) VALUES (?, ?, ?, ?)", (self._mark(secret), name, at, at))
        return secret

    @staticmethod
    def _mark(secret):
        """The database holds no secret that would let somebody in."""
        return hashlib.sha256(secret.encode('utf-8')).hexdigest()

    def _person(self, row):
        name, role, number = row[0], row[1], row[2]
        if role in PEOPLE:
            try:
                thing = self.lists[PEOPLE[role]].get(number)
            except (KeyError, RuleBroken):
                return None
            if getattr(thing, 'closed', ''):
                return None
        elif role not in ROLES:
            return None
        return Person(name, role, number)

    def person(self, secret):
        """Who has this session, as the account is now; None when it has ended."""
        if not secret:
            return None
        mark = self._mark(secret)
        row = self.db.run("SELECT name, began, seen FROM signin_session WHERE mark = ?", (mark,)).fetchone()
        if row is None:
            return None
        at = self.clock()
        if (row[1] < text_of(at - datetime.timedelta(hours=WHOLE))
                or row[2] < text_of(at - datetime.timedelta(minutes=IDLE))):
            self.log_off(secret)
            return None
        account = self._account(row[0])
        if account is None or not account[8]:
            return None
        person = self._person(account)
        if person is not None and row[2] != text_of(at):
            self.db.run("UPDATE signin_session SET seen = ? WHERE mark = ?", (text_of(at), mark))
        return person

    def log_off(self, secret):
        self.db.run("DELETE FROM signin_session WHERE mark = ?", (self._mark(secret or ''),))


class Scoped:
    """A list as one person may use it. What is not named here cannot be reached through it."""

    def __init__(self, raw, person):
        self._raw = raw
        self._who = person
        self._rule = RULES[raw.plural]

    # ---- what the person may do
    def may(self, op):
        role = self._who.role
        only = self._rule['only'].get(op)
        if role in PEOPLE:
            return op in self._rule['may'].get(role, ())
        return role in ROLES and (only is None or role in only)

    def must(self, op):
        if not self.may(op):
            raise NotAllowed("a " + self._who.role + " may not " + op + " the " + self._raw.plural)

    def _mine(self, number, thing, now=True):
        """Is this thing inside what the person may see? now=False: or was it, whatever its state is today?"""
        if self._who.role not in PEOPLE:
            return True
        for field, value in self._rule['when'].get(self._who.role, ()):
            if now and getattr(thing, field) != value:
                return False
        whose = self._rule['whose'].get(self._who.role)
        if whose is None:
            return True
        if whose[0] == 'self':
            return number == self._who.number
        held = getattr(thing, whose[1])
        if whose[0] == 'owner':
            return held == self._who.number
        above = getattr(self._raw, whose[2])
        return Scoped(above, self._who)._mine(held, above.get(held), now)

    def fixed(self):
        """Values of the form that the person cannot choose: whose the new thing is."""
        whose = self._rule['whose'].get(self._who.role)
        if whose and whose[0] == 'owner':
            return {whose[3]: self._who.number}
        return {}

    # ---- reading
    def _seen(self, pairs):
        self.must('see')
        return [(number, thing) for number, thing in pairs if self._mine(number, thing)]

    def get(self, number):
        self.must('see')
        thing = self._raw.get(number)
        if not self._mine(number, thing):
            # the same words as for a number that is not there
            raise RuleBroken("there is no " + self._rule['one'] + " " + str(number))
        return thing

    def named(self, number, title):
        """What a thing is called, also when it is no longer shown: what a person bought keeps its name."""
        self.must('see')
        thing = self._raw.get(number)
        return getattr(thing, title) if self._mine(number, thing, now=False) else ''

    def all(self):
        return self._seen(self._raw.all())

    def find(self, text):
        return self._seen(self._raw.find(text))

    def where(self, field, value):
        return self._seen(self._raw.where(field, value))

    def of(self, number, whose=None):
        return self._seen(self._raw.of(number, whose))

    def count(self):
        return len(self.all())

    def count_of(self, number, whose=None):
        return len(self.of(number, whose))

    def open_count_of(self, number, whose=None):
        return len([number for number, thing in self.of(number, whose) if not getattr(thing, 'closed', '')])

    def marked(self, thing):
        return self._raw.marked(thing)

    def due(self, number):
        self.get(number)
        return self._raw.due(number)

    def overdue(self, number):
        self.get(number)
        return self._raw.overdue(number)

    def __getattr__(self, name):
        # a total is added up over what the person sees
        if name.startswith('total_') and callable(getattr(type(self._raw), name, None)):
            return getattr(type(self._raw), name).__get__(self)
        raise AttributeError(name)

    def above(self, name):
        """A list that the things of this one belong to, as this person has it."""
        if name not in self._rule['owners']:
            raise AttributeError(name)
        return Scoped(getattr(self._raw, name), self._who)

    @property
    def plural(self):
        return self._raw.plural

    @property
    def said(self):
        return self._raw.said

    @property
    def holders(self):
        seen = [Scoped(held, self._who) for held in self._raw.holders]
        return [held for held in seen if held.may('see')]

    # ---- changing
    def add(self, *values):
        self.must('add')
        whose = self._rule['whose'].get(self._who.role)
        if whose and whose[0] == 'owner' and values[whose[4]] != self._who.number:
            raise NotAllowed("a " + self._who.role + " adds only things of their own")
        # what it is added to must be there for this person: another's order is not
        for place, name in enumerate(self._rule['owners']):
            above = Scoped(getattr(self._raw, name), self._who)
            if above.may('see'):
                above.get(values[place])
        return self._raw.add(*values)

    def change(self, number, *values):
        self.must('change')
        self.get(number)
        return self._raw.change(number, *values)

    def act(self, number, action, *values):
        self.must(action)
        self.get(number)
        return self._raw.act(number, action, *values)

    def close_one(self, number):
        self.must('close')
        self.get(number)
        return self._raw.close_one(number)

    def remove(self, number):
        self.must('remove')
        self.get(number)
        return self._raw.remove(number)


def main(words):
    import getpass
    from app import lists_of, on_mysql
    accounts = Accounts(lists_of(on_mysql()), on_mysql=on_mysql())

    def asked():
        first = getpass.getpass("Password: ")
        if first != getpass.getpass("The same again: "):
            raise RuleBroken("the two are not the same")
        return first
    try:
        if words[:1] == ['add'] and len(words) in (3, 4):
            number = int(words[3]) if len(words) == 4 else None
            password = asked() if accounts.directory is None else ''
            print("made:", accounts.add(words[1], words[2], password, number))
        elif words == ['list']:
            for name, role, number, is_on in accounts.all():
                print(name, role, number if number is not None else '', '' if is_on else '(shut)')
        elif words[:1] == ['password'] and len(words) == 2:
            accounts.password(words[1], asked())
        elif words[:1] in (['on'], ['off']) and len(words) == 2:
            accounts.turn(words[1], words[0] == 'on')
        else:
            print(__doc__)
            return 1
    except (RuleBroken, ValueError) as broken:
        print("not done:", broken)
        return 1
    return 0


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
::END

::resource APP_PY
"""Package @PACKAGE@: the whole app at one address, with a page for each list.

@HEADER@

Run:  python3 app.py [PORT]     then open http://127.0.0.1:8000
With MYSQL_HOST set (and MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DATABASE) the
lists are on that MySQL server; without it, in a sqlite3 file here.
#IF signed
Nobody sees a page before the log on. Make the first account at this machine:
  python3 signin.py add NAME ROLE
It answers this machine only. To let others in, put a web server with HTTPS before it
and set P42_HTTPS=1, so that the session is sent over HTTPS only.
#ELSE
One user, on this machine only: there is no sign-in.
#END
"""
#IF signed
import hashlib
#END
import html
import os
import secrets
import sys
#IF signed
from http.cookies import CookieError, SimpleCookie
#END
from urllib.parse import parse_qs, parse_qsl, urlencode, urlsplit

from look import document, head, note
from rule_broken import RuleBroken
@IMPORTS@
#IF signed
from scope import PEOPLE, SIGN_UP
from signin import Accounts, NotAllowed, Scoped
#END

# the address of a page, the words in the menu, the page
PAGES = (
@PAGES@
)
LARGEST = 1000000        # letters of a form
HEADERS = [
    ('Content-Security-Policy', "default-src 'none'; style-src 'unsafe-inline'; form-action 'self'; frame-ancestors 'none'; base-uri 'none'"),
    ('X-Content-Type-Options', 'nosniff'),
    ('Referrer-Policy', 'same-origin'),
    ('Cache-Control', 'no-store'),
]


def on_mysql():
    """The arguments of a MySQL server, or None for the file here."""
    if not os.environ.get('MYSQL_HOST'):
        return None
    return {'host': os.environ['MYSQL_HOST'], 'port': int(os.environ.get('MYSQL_PORT', '3306')),
            'user': os.environ.get('MYSQL_USER', '@PLACE@'), 'password': os.environ.get('MYSQL_PASSWORD', ''),
            'database': os.environ.get('MYSQL_DATABASE', '@PLACE@')}


def lists_of(link=None, **where):
    """Every list of the app by its name, each opened with the lists its things belong to."""
    lists = {}
@LISTS@
    return lists


def page(title, body, said='', menu=''):
    return document(title, note(said, True) + body, menu, small=True)


#IF signed
def make_site(lists, accounts):
#ELSE
def make_site(lists):
#END
    told = {}
#IF signed
    pages = {name: module for address, name, module in PAGES}

    def cookie(secret, seconds):
        line = 'signin=' + secret + '; Path=/; HttpOnly; SameSite=Strict; Max-Age=' + str(seconds)
        return ('Set-Cookie', line + ('; Secure' if os.environ.get('P42_HTTPS') == '1' else ''))

    def secret_of(environ):
        try:
            held = SimpleCookie(environ.get('HTTP_COOKIE', '')).get('signin')
        except CookieError:
            return ''
        return held.value if held else ''

    def form_of(environ):
        size = int(environ.get('CONTENT_LENGTH') or 0)
        return {key: value[0] for key, value in
                parse_qs(environ['wsgi.input'].read(size).decode('utf-8'), keep_blank_values=True).items()}

    def log_on_page(said='', name=''):
        body = ('<form method="post" action="/logon">'
                '<div class="field"><label>Name<br><input name="name" autocomplete="username" required value="' + html.escape(name, quote=True) + '"></label></div>'
                '<div class="field"><label>Password<br><input type="password" name="password" autocomplete="current-password" required></label></div>'
                '<button class="main">Log on</button></form>')
        for role in SIGN_UP:
            if accounts.directory is None:
                body += '<p><a href="/signup/' + role.replace(' ', '-') + '">New here? Make an account</a></p>'
        return page('Log on', body, said)

    def sign_up_page(role, said='', values=None):
        module = pages[PEOPLE[role]]
        return page('Make an account', '<form method="post" action="/signup/' + role.replace(' ', '-') + '">'
                    + module.fields(values or {}, said)
                    + '<div class="field"><label>Password<br><input type="password" name="password" autocomplete="new-password" required></label></div>'
                    '<div class="do"><button class="main">Make the account</button><a class="button" href="/">Back</a></div></form>', said)

    def password_page(token, said=''):
        return page('A new password', '<form method="post" action="/password"><input type="hidden" name="token" value="' + token + '">'
                    '<div class="field"><label>The password now<br><input type="password" name="now" autocomplete="current-password" required></label></div>'
                    '<div class="field"><label>The new one<br><input type="password" name="new" autocomplete="new-password" required></label></div>'
                    '<div class="do"><button class="main">Change</button><a class="button" href="/">Back</a></div></form>', said)
#ELSE
    token = secrets.token_hex(16)
#END

    def site(environ, start_response):
        path = environ.get('PATH_INFO', '/')
        method = environ.get('REQUEST_METHOD', 'GET')

        def answer(status, text, more=()):
            start_response(status, [('Content-Type', 'text/html; charset=utf-8')] + HEADERS + list(more))
            return [text.encode('utf-8')]

        def go(address, more=()):
            start_response('303 See Other', [('Location', address)] + HEADERS + list(more))
            return [b'']

        if method == 'POST':
            size = environ.get('CONTENT_LENGTH') or '0'
            if not size.isdigit() or int(size) > LARGEST:
                return answer('413 Content Too Large', page('Too large', '<p>The form is too large.</p>'))
            # a browser says where a form comes from; another site's is refused
            if environ.get('HTTP_SEC_FETCH_SITE', 'same-origin') not in ('same-origin', 'none'):
                return answer('400 Bad Request', page('Refused', '<p>The form is not from this app.</p>'))
#IF signed
        secret = secret_of(environ)
        person = accounts.person(secret)
        if person is None:
            try:
                if method == 'POST' and path == '/logon':
                    form = form_of(environ)
                    try:
                        # a log on always gives a new secret
                        secret = accounts.log_on(form.get('name', ''), form.get('password', ''))
                    except RuleBroken as broken:
                        return answer('403 Forbidden', log_on_page(str(broken), form.get('name', '')))
                    return go('/', [cookie(secret, 43200)])
                if path.startswith('/signup/') and accounts.directory is None:
                    role = path[8:].replace('-', ' ')
                    if role in SIGN_UP:
                        if method != 'POST':
                            return answer('200 OK', sign_up_page(role))
                        form = form_of(environ)
                        module = pages[PEOPLE[role]]
                        try:
                            name = accounts.sign_up(role, module.given({key: [value] for key, value in form.items()}), form.get('password', ''))
                            return go('/', [cookie(accounts.log_on(name, form.get('password', '')), 43200)])
                        except RuleBroken as broken:
                            return answer('200 OK', sign_up_page(role, str(broken), form))
            except ValueError:
                return answer('400 Bad Request', log_on_page('The form could not be read.'))
            return answer('200 OK' if path == '/' else '403 Forbidden', log_on_page())
        # a form of this session and of no other
        token = hashlib.sha256(('form ' + secret).encode('utf-8')).hexdigest()
        if path in ('/logoff', '/password', '/logon'):
            said = ''
            if method == 'POST':
                try:
                    form = form_of(environ)
                except ValueError:
                    form = {}
                if not secrets.compare_digest(form.get('token', '').encode('utf-8'), token.encode('utf-8')):
                    return answer('400 Bad Request', page('Refused', '<p>The form is not from this page. <a href="/">Load it again.</a></p>'))
                if path == '/logoff':
                    accounts.log_off(secret)
                    return go('/', [cookie('', 0)])
                if path == '/password':
                    try:
                        # the same check, and the same count of wrong tries, as a log on
                        accounts.log_off(accounts.log_on(person.name, form.get('now', '')))
                        accounts.password(person.name, form.get('new', ''))
                        return go('/', [cookie(accounts.log_on(person.name, form.get('new', '')), 43200)])
                    except RuleBroken as broken:
                        said = str(broken)
            if path == '/password' and accounts.directory is None:
                return answer('200 OK', password_page(token, said))
            return go('/')
        seen = {name: Scoped(store, person) for name, store in lists.items()}
        shown = [entry for entry in PAGES if seen[entry[1]].may('see')]
#ELSE
        seen = lists
        shown = PAGES
#END
        who = ''
#IF signed
        who = ('<form method="post" action="/logoff" class="who"><input type="hidden" name="token" value="' + token + '">'
               '<span class="name">' + html.escape(person.name) + ' (' + html.escape(person.role) + ')</span>'
               + ('<a href="/password">Password</a>' if accounts.directory is None else '') + '<button>Log off</button></form>')
#END
        links = [(address, name) for address, name, module in shown]
        menu = head(links, who=who)
        if path == '/':
            if shown:
                return go('/' + shown[0][0] + '/')
            return answer('200 OK', page('Nothing here', '<p>There is nothing here for you yet.</p>', menu=menu))
        address, slash, rest = path[1:].partition('/')
        known = [entry for entry in shown if entry[0] == address]
        if not known:
            return answer('404 Not Found', page('Not found', '<p>There is no such page.</p>', menu=menu))
        if not slash:
            return go('/' + address + '/')
        # what the last form did is said once, on the page that is loaded after it
        said = told.pop(token, '') if method == 'GET' else ''
        inner = dict(environ, PATH_INFO='/' + rest, SCRIPT_NAME=environ.get('SCRIPT_NAME', '') + '/' + address)
        inner['plan42.said'] = said
        listed = known[0][2].make_app(seen[known[0][1]], token=token, base='/' + address, menu=head(links, address, who))
        got = {}
        body = listed(inner, lambda status, headers: got.update(status=status, headers=headers))
        done = dict(got['headers']).get('X-Done')
        if done:
            if len(told) > 1000:
                told.clear()
            told[token] = bytes.fromhex(done).decode('utf-8')
            back = ''
            for name, value in parse_qsl(urlsplit(environ.get('HTTP_REFERER', '')).query):
                # back to the same part of the list
                if name in lists or name in ('field', 'value'):
                    back += ('&' if back else '?') + urlencode({name: value})
            return go('/' + address + '/' + back)
        start_response(got['status'], got['headers'] + HEADERS)
        return body

    return site


def main(port=8000):
    from wsgiref.simple_server import make_server
    link = on_mysql()
    lists = lists_of(link)
#IF signed
    accounts = Accounts(lists, on_mysql=link)
    if not accounts.all():
        print('There is no account yet. Make the first one:  python3 signin.py add NAME ' + @FIRST@)
    site = make_site(lists, accounts)
#ELSE
    site = make_site(lists)
#END
    with make_server('127.0.0.1', port, site) as server:
        print('http://127.0.0.1:' + str(port))
        server.serve_forever()


if __name__ == "__main__":
    main(int(sys.argv[1]) if len(sys.argv) > 1 else 8000)
::END

::resource TEST_SIGNIN_PY
"""Test of the log on and of who may do what: @HEADER@"""
import datetime
import io
from urllib.parse import urlencode

from app import PAGES, lists_of, make_site
from rule_broken import RuleBroken
from scope import NAMED_BY, PEOPLE, ROLES, RULES, SIGN_UP
from signin import IDLE, SHORTEST, TRIES, WAIT, WHOLE, Accounts, NotAllowed, Person, Scoped

checks = 0


def check(ok, what):
    global checks
    if not ok:
        raise SystemExit("FAIL " + what)
    checks += 1


def refused(call, *values, by=RuleBroken):
    try:
        call(*values)
    except by:
        return True
    return False


class Directory:
    """In the place of an LDAP server: it lets in who is in its book."""

    def __init__(self, book):
        self.book = book

    def right(self, name, password):
        return bool(password) and self.book.get(name) == password


lists = lists_of(path=':memory:')
made = {name: [] for name in lists}
# two of everything; the second belongs to another person than the first
@MADE@

# ---- the accounts
GOOD = 'correct horse 42'
time = [datetime.datetime(2027, 1, 2, 9, 0, 0)]
accounts = Accounts(lists, path=':memory:', rounds=1000)
accounts.directory = None
accounts.clock = lambda: time[0]
accounts.add('Person One', ROLES[0], GOOD)
check(refused(accounts.add, 'person  one', ROLES[0], GOOD), 'two accounts with one name are refused')
check(refused(accounts.add, 'two', 'no such role', GOOD), 'an account with a role that is not there is refused')
check(refused(accounts.add, 'two', ROLES[0], 'x' * (SHORTEST - 1)), 'a short password is refused')
check(refused(accounts.add, 'two', ROLES[0], 'x' * SHORTEST), 'a password of one letter is refused')
kept = str(accounts.db.run('SELECT * FROM signin_account').fetchall())
check('person one' in kept and GOOD not in kept, 'the password is not kept')


def why(name, password):
    try:
        accounts.log_on(name, password)
    except RuleBroken as broken:
        return str(broken)
    return ''


first = accounts.log_on('PERSON ONE', GOOD)
check(accounts.person(first).role == ROLES[0], 'the right password lets in')
check(first not in str(accounts.db.run('SELECT * FROM signin_session').fetchall()), 'the secret of a session is not kept')
check(accounts.person('') is None and accounts.person('x') is None, 'without a session there is nobody')
check(why('person one', 'wrong') == why('nobody', 'wrong') != '', 'a wrong name and a wrong password are refused with the same words')
for n in range(TRIES - 1):
    why('person one', 'wrong')
check(why('person one', GOOD) != '', 'after too many wrong tries the right password does not let in')
time[0] += datetime.timedelta(minutes=WAIT + 1)
second = accounts.log_on('person one', GOOD)
check(accounts.person(second) is not None, 'after the wait it does')
time[0] += datetime.timedelta(minutes=IDLE + 1)
check(accounts.person(second) is None, 'a session without a click ends')
third = accounts.log_on('person one', GOOD)
for n in range(WHOLE * 60 // (IDLE - 1) + 2):
    time[0] += datetime.timedelta(minutes=IDLE - 1)
    last = accounts.person(third)
check(last is None, 'a session ends after a day of work in any case')
fourth = accounts.log_on('person one', GOOD)
accounts.log_off(fourth)
check(accounts.person(fourth) is None, 'after the log off the session is gone')
fifth = accounts.log_on('person one', GOOD)
accounts.password('person one', GOOD + '!')
check(accounts.person(fifth) is None and why('person one', GOOD) != '', 'a new password ends every session, and the old one is no good')
sixth = accounts.log_on('person one', GOOD + '!')
accounts.turn('person one', False)
check(accounts.person(sixth) is None and why('person one', GOOD + '!') != '', 'an account that is shut lets nobody in')
ldap = Accounts(lists, path=':memory:', directory=Directory({'person one': 'of the directory'}))
ldap.add('person one', ROLES[0])
check(ldap.person(ldap.log_on('person one', 'of the directory')).name == 'person one', 'a directory can check the password')
check(refused(ldap.log_on, 'person one', '') and refused(ldap.log_on, 'person one', 'wrong'), 'what the directory refuses is refused, an empty password too')

# ---- who may do what, asked of the lists themselves and not of a page
@RULES@

# ---- the app, called with no socket
time[0] = datetime.datetime.now()
accounts.turn('person one', True)
site = make_site(lists, accounts)
jar = {'signin': ''}


def call(method, path, form=None, more=None):
    body = urlencode(form or {}).encode('utf-8')
    seen = {}
    environ = {'REQUEST_METHOD': method, 'PATH_INFO': path, 'QUERY_STRING': '', 'CONTENT_LENGTH': str(len(body)),
               'wsgi.input': io.BytesIO(body), 'HTTP_COOKIE': 'signin=' + jar['signin']}
    environ.update(more or {})
    text = b''.join(site(environ, lambda status, headers: seen.update(status=status, headers=headers))).decode('utf-8')
    for name, value in seen['headers']:
        if name == 'Set-Cookie':
            jar['signin'] = value.split(';')[0].split('=', 1)[1]
            jar['line'] = value
    return seen['status'][:3], text


def token_of(text):
    at = text.index('name="token" value="') + 20
    return text[at:text.index('"', at)]


for address, name, module in PAGES:
    status, text = call('GET', '/' + address + '/')
    check(status == '403' and module.TITLE not in text, 'without a log on nobody sees the page of ' + name)
    status, text = call('POST', '/' + address + '/add', {'token': 'x'})
    check(status == '403', 'without a log on nothing is added to ' + name)
status, text = call('POST', '/logon', {'name': 'person one', 'password': 'wrong'})
check(status == '403' and not jar['signin'], 'a wrong password gives no session')
status, text = call('POST', '/logon', {'name': 'person one', 'password': GOOD + '!'}, {'HTTP_SEC_FETCH_SITE': 'cross-site'})
check(status == '400' and not jar['signin'], 'a form from another site is refused')
status, text = call('POST', '/logon', {'name': 'person one', 'password': GOOD + '!'})
check(status == '303' and jar['signin'] and 'HttpOnly' in jar['line'] and 'SameSite=Strict' in jar['line'], 'the log on gives a session that a script cannot read')
boss = Person('person one', ROLES[0])
for address, name, module in PAGES:
    status, text = call('GET', '/' + address + '/')
    check((status == '200') == Scoped(lists[name], boss).may('see'), 'the page of ' + name + ' is there for who may see it')
    if status == '200':
        check('person one' in text and 'Log off' in text, 'the page says who is there')
        status, text = call('POST', '/' + address + '/add', {'token': 'x'})
        check(status == '400', 'a form that is not of this session is refused')
status, text = call('GET', '/password')
token = token_of(text)
status, text = call('POST', '/password', {'token': token, 'now': 'wrong', 'new': GOOD + '?'})
check(accounts.person(jar['signin']) is not None and 'not right' in text, 'a new password needs the one of now')
held = jar['signin']
status, text = call('POST', '/password', {'token': token, 'now': GOOD + '!', 'new': GOOD + '?'})
check(status == '303' and accounts.person(held) is None and accounts.person(jar['signin']) is not None, 'after a new password only this browser is in')
held = jar['signin']
status, text = call('GET', '/password')
token = token_of(text)
status, text = call('POST', '/logoff', {'token': 'x'})
check(status == '400' and accounts.person(held) is not None, 'a form of somebody else cannot log a person off')
status, text = call('POST', '/logoff', {'token': token})
check(status == '303' and not jar['signin'] and accounts.person(held) is None, 'the log off ends the session')
@SIGNUP@
print("PASS python3 log on and permissions:", checks, "checks")
::END

::resource TEST_APP_PY
"""Test of the app at one address: @HEADER@"""
import io

from app import LARGEST, PAGES, lists_of, make_site

checks = 0


def check(ok, what):
    global checks
    if not ok:
        raise SystemExit("FAIL " + what)
    checks += 1


site = make_site(lists_of(path=':memory:'))


def call(method, path, more=None):
    seen = {}
    environ = {'REQUEST_METHOD': method, 'PATH_INFO': path, 'QUERY_STRING': '', 'CONTENT_LENGTH': '0', 'wsgi.input': io.BytesIO(b'')}
    environ.update(more or {})
    text = b''.join(site(environ, lambda status, headers: seen.update(status=status, headers=dict(headers)))).decode('utf-8')
    return seen['status'][:3], text, seen['headers']


status, text, headers = call('GET', '/')
check(status == '303' and headers['Location'] == '/' + PAGES[0][0] + '/', 'the first page comes first')
for address, name, module in PAGES:
    status, text, headers = call('GET', '/' + address + '/')
    check(status == '200' and module.TITLE.split()[0][:3] in text, 'the page of ' + name + ' is there')
    check(all('href="/' + other + '/"' in text for other, listed, page in PAGES), 'the menu leads to every page')
    check('action="/add"' not in text and 'href="/?' not in text, 'the forms and links of a page lead to that page')
    check(call('POST', '/' + address + '/add')[0] == '400', 'a form that is not of this page is refused')
check(call('GET', '/nowhere/')[0] == '404', 'an address that is not there is said')
check(call('POST', '/' + PAGES[0][0] + '/add', {'CONTENT_LENGTH': str(LARGEST + 1)})[0] == '413', 'a form that is too large is refused')
check(call('POST', '/' + PAGES[0][0] + '/add', {'HTTP_SEC_FETCH_SITE': 'cross-site'})[0] == '400', 'a form from another site is refused')
print("PASS python3 app at one address:", checks, "checks")
::END

::resource SCOPE_CLS
/* Package @PACKAGE@: what a person may see and do.
   @HEADER@

   Written once for the whole package: a list as one person may use it.
     person = .Person~new("ann@x.org", "@EXAMPLE@", 12)
     mine = .Scoped~new(orders, person)
     do number over mine~all ...
   What is not granted is refused; another person's things do not exist.
   WHO the person is must be checked before this: the log on is not here. */

::class Person public
::attribute name get
::attribute role get
::attribute number get
::method init
  expose name role number
  use strict arg name, role, number = ""

::class Scoped public
::method init
  expose raw who rule people roles
  use strict arg raw, who
  all = scopeRules()
  people = all["people"]
  roles = all["roles"]
  rule = all["lists"][raw~plural]
  if rule == .nil then raise syntax 93.900 array("there are no rules for the list of" raw~plural)

/* ---- what the person may do */
::method may
  expose who rule people roles
  use arg op
  op = op~lower
  if people~hasItem(who~role) then do
    granted = rule["may"][who~role]
    if granted == .nil then return .false
    return granted~hasItem(op)
  end
  if \roles~hasItem(who~role) then return .false
  only = rule["only"][op]
  if only == .nil then return .true
  return only~hasItem(who~role)

::method must
  expose raw who
  use arg op
  if \self~may(op) then raise syntax 93.900 array("a" who~role "may not" op "the" raw~plural)

/* is this thing inside what the person may see? */
::method mine private
  expose raw who rule people
  use arg number
  if \people~hasItem(who~role) then return .true
  when = rule["when"][who~role]
  if when \== .nil then do pair over when
    if raw~get(number)~sendWith(pair[1], .array~new) \= pair[2] then return .false
  end
  whose = rule["whose"][who~role]
  if whose == .nil then return .true
  if whose[1] == "self" then return number = who~number
  above = self~above(whose[2])
  held = raw~ownerNumber(number, above~plural)
  if whose[1] == "owner" then return held = who~number
  return .Scoped~new(above, who)~sees(held)

::method sees
  use arg number
  return self~mine(number)

/* the k-th list that the things of this list belong to */
::method above private
  expose raw
  use arg k
  if k == 1 then return raw~owners
  return raw~sendWith("OWNERS"k, .array~new)

/* ---- reading */
::method seen private
  use arg numbers
  self~must("see")
  out = .array~new
  do number over numbers
    if self~mine(number) then out~append(number)
  end
  return out

/* a copy: a change goes through act and change, which ask first */
::method get
  expose raw rule
  use arg number
  self~must("see")
  thing = raw~get(number)
  if \self~mine(number) then raise syntax 93.900 array("there is no" rule["one"] number)
  return thing~copy

::method all
  expose raw
  return self~seen(raw~all)

::method find
  expose raw
  use arg text
  return self~seen(raw~find(text))

::method where
  expose raw
  use arg field, value
  return self~seen(raw~where(field, value))

::method of
  expose raw
  return self~seen(raw~sendWith("OF", arg(1, "A")))

::method count
  return self~all~items

::method countOf
  return self~sendWith("OF", arg(1, "A"))~items

::method openCountOf
  n = 0
  do number over self~sendWith("OF", arg(1, "A"))
    if self~closed(number) == "" then n = n + 1
  end
  return n

::method closed
  expose raw
  use arg number
  self~get(number)
  if \raw~hasMethod("CLOSED") then return ""
  return raw~closed(number)

::method added
  expose raw
  use arg number
  self~get(number)
  return raw~added(number)

::method due
  expose raw
  use arg number
  self~get(number)
  return raw~due(number)

::method overdue
  expose raw
  use arg number
  self~get(number)
  return raw~overdue(number)

::method plural
  expose raw
  return raw~plural

::method said
  expose raw
  return raw~said

/* a total is added up over what the person sees */
::method unknown
  expose raw
  use arg name, given
  if name~left(5) \== "TOTAL" | \raw~hasMethod(name) then raise syntax 97.1 array(self, name)
  numeric digits 20
  total = 0
  if name~right(2) == "OF" then do
    do number over self~sendWith("OF", given)
      total = total + self~get(number)~sendWith(name~substr(6, name~length - 7), .array~new)
    end
    return total
  end
  do number over self~all
    total = total + self~get(number)~sendWith(name~substr(6), .array~new)
  end
  return total

/* ---- changing */
::method add
  expose raw who rule people
  self~must("add")
  given = arg(1, "A")
  if people~hasItem(who~role) then do
    whose = rule["whose"][who~role]
    if whose \== .nil then if whose[1] == "owner" then if given[whose[2]] \= who~number then raise syntax 93.900 array("a" who~role "adds only things of their own")
    /* what it is added to must be there for this person: another's order is not */
    do k = 1 to rule["owners"]
      above = .Scoped~new(self~above(k), who)
      if above~may("see") then above~get(given[k])
    end
  end
  return raw~sendWith("ADD", given)

::method change
  expose raw
  use arg number
  self~must("change")
  self~get(number)
  raw~sendWith("CHANGE", arg(1, "A"))

::method act
  expose raw
  use arg number, action
  self~must(action)
  self~get(number)
  raw~sendWith("ACT", arg(1, "A"))

::method closeOne
  expose raw
  use arg number
  self~must("close")
  self~get(number)
  raw~closeOne(number)

::method remove
  expose raw
  use arg number
  self~must("remove")
  self~get(number)
  raw~remove(number)

/* ---- the rules, derived from the statements
   only   an action that is kept for these roles
   may    what people of a list may do, and nothing else
   when   they see a thing only while its value is this
   whose  what ties a thing to the person: it is the person, or it belongs to
          the person through the k-th list above it, or through a thing of it */
::routine scopeRules public
  all = .directory~new
  lists = .directory~new
  all["lists"] = lists
@TABLES@
  return all
::END

::resource TEST_SCOPE_REX
/* Test of who may see and do what: @HEADER@ */
checks = 0
lists = .directory~new
made = .directory~new
/* two of everything; the second belongs to another person than the first */
@MADE@
@RULES@
say "PASS oorexx permissions:" checks "checks"
exit 0

check: procedure expose checks
  use arg ok, what
  if \ok then do
    say "FAIL" what
    exit 1
  end
  checks = checks + 1
  return

/* .true when the list refuses for this reason, and for no other */
refused: procedure
  use strict arg list, method, given, reason
  signal on syntax
  list~sendWith(method, given)
  return .false
syntax:
  return condition("O")~message~pos(reason) > 0

::requires "scope.cls"
@REQUIRES@
::END

::resource LOOK_PY
"""Package @PACKAGE@: how every page looks and works, on a phone and on a desk.

@HEADER@

Written once. A page (x_web.py) only says what it shows; this module draws it, by
the rules of LAYOUT.md. Change the look here and every page follows.
No script and no file from elsewhere is used.
"""
import copy
import html
import secrets
from urllib.parse import parse_qs, urlencode

from rule_broken import RuleBroken

BRAND = "@BRAND@"
MOST_CHOICES = 300       # of things to pick from; above that the number is typed

STYLE = """
:root { color-scheme: light dark; --ground: #f6f5f2; --card: #ffffff; --ink: #1f2023; --soft: #5d6068; --line: #dcdad4;
  --act: #1d5c4c; --on-act: #ffffff; --warn: #a3261c; --tag: #e6ece9; }
@media (prefers-color-scheme: dark) { :root { --ground: #17181b; --card: #212328; --ink: #ecebe7; --soft: #a5a8b0; --line: #383b42;
  --act: #7cc7b0; --on-act: #10231d; --warn: #ff9d8f; --tag: #2d3a36; } }
* { box-sizing: border-box; }
body { margin: 0; background: var(--ground); color: var(--ink); font: 16px/1.45 system-ui, sans-serif; overflow-wrap: anywhere; }
header { background: var(--card); border-bottom: 1px solid var(--line); }
header > div { max-width: 1120px; margin: 0 auto; padding: 8px 16px 0; display: flex; flex-wrap: wrap; align-items: center; gap: 0 16px; }
.brand { font-weight: 700; font-size: 18px; }
.who { flex: 1 1 0; justify-content: flex-end; margin-left: auto; display: flex; align-items: center; gap: 8px; color: var(--soft); font-size: 14px; min-width: 0; }
.who .name { overflow: hidden; text-overflow: ellipsis; white-space: nowrap; max-width: 36vw; }
.who a, .who button { display: inline-flex; flex-shrink: 0; white-space: nowrap; align-items: center; min-height: 44px; padding: 0 4px; border: 0; color: var(--act); font-size: 14px; }
nav { order: 9; width: 100%; display: flex; gap: 4px; overflow-x: auto; }
nav a { padding: 11px 12px; min-height: 44px; white-space: nowrap; color: var(--ink); text-decoration: none; border-bottom: 3px solid transparent; }
nav a.here { border-color: var(--act); font-weight: 600; }
main { max-width: 1120px; margin: 0 auto; padding: 16px; }
main.small { max-width: 440px; }
h1 { font-size: 24px; line-height: 1.2; margin: 4px 0 16px; }
a { color: var(--act); }
label { display: block; font-weight: 600; }
.field { margin: 0 0 14px; }
input, select, textarea { display: block; width: 100%; min-height: 44px; margin-top: 4px; padding: 9px 11px; font: inherit; font-weight: 400;
  color: inherit; background: var(--ground); border: 1px solid var(--soft); border-radius: 8px; }
input[type=number] { max-width: 11em; }
button, .button { display: inline-flex; flex-shrink: 0; white-space: nowrap; align-items: center; min-height: 44px; padding: 9px 15px; font: inherit; font-weight: 600; cursor: pointer;
  color: var(--ink); background: transparent; border: 1px solid var(--soft); border-radius: 8px; text-decoration: none; }
button.main { color: var(--on-act); background: var(--act); border-color: var(--act); }
button.end { color: var(--warn); border-color: var(--warn); }
:focus-visible { outline: 3px solid var(--act); outline-offset: 2px; }
.said { margin: 0 0 16px; padding: 12px 14px; border-left: 4px solid var(--act); background: var(--card); }
.said.no { border-color: var(--warn); }
details.add { background: var(--card); border: 1px solid var(--line); border-radius: 10px; margin-bottom: 16px; }
details.add summary { padding: 11px 15px; min-height: 44px; font-weight: 600; cursor: pointer; color: var(--act); }
details.add form { padding: 4px 15px 15px; }
.find { display: flex; gap: 8px; margin-bottom: 12px; }
.find input { margin: 0; background: var(--card); }
.show { display: flex; gap: 8px; overflow-x: auto; margin: 0 0 12px; }
.show a { padding: 9px 14px; min-height: 44px; white-space: nowrap; border: 1px solid var(--line); border-radius: 22px; color: var(--ink); text-decoration: none; background: var(--card); }
.show a.here { border-color: var(--act); color: var(--act); font-weight: 600; }
.how { color: var(--soft); margin: 0 0 12px; }
.total { font-weight: 600; margin: 0 0 12px; }
ul.list, ul.parts { list-style: none; margin: 0; padding: 0; }
ul.list { display: grid; gap: 12px; }
ul.list > li { background: var(--card); border: 1px solid var(--line); border-radius: 10px; padding: 14px 15px; }
ul.list > li.marked { border-left: 5px solid var(--warn); }
.top { display: flex; flex-wrap: wrap; align-items: baseline; gap: 4px 10px; }
.top b { font-size: 18px; line-height: 1.25; }
.top small, .meta { color: var(--soft); font-size: 14px; }
.tag { font-size: 14px; padding: 2px 10px; border-radius: 12px; background: var(--tag); }
.tag.warn { color: var(--warn); background: transparent; border: 1px solid var(--warn); font-weight: 600; }
.long { margin: 6px 0 0; }
.values { display: flex; flex-wrap: wrap; gap: 4px 20px; margin: 8px 0 0; }
.values i { font-style: normal; color: var(--soft); }
ul.parts { margin-top: 10px; border-top: 1px solid var(--line); }
ul.parts li { display: flex; flex-wrap: wrap; gap: 2px 14px; padding: 8px 0; border-bottom: 1px solid var(--line); }
ul.parts li span:first-child { flex: 1 1 10em; }
ul.parts i { font-style: normal; color: var(--soft); }
.do { display: flex; flex-wrap: wrap; gap: 8px; margin-top: 12px; }
.do form { display: flex; gap: 6px; margin: 0; }
.do input { width: 6em; margin: 0; }
@media (min-width: 900px) {
  .desk { display: grid; grid-template-columns: 340px 1fr; gap: 24px; align-items: start; }
  .desk > .list-side { grid-column: 2; grid-row: 1; min-width: 0; }
  .desk > .add { grid-column: 1; grid-row: 1; position: sticky; top: 16px; }
}
"""


def text(value):
    return html.escape(str(value), quote=True)


def figure(value, places):
    """A number as people read it: 9.50, and not 9.5."""
    return '%.*f' % (places, value) if places else str(value)


def capital(words):
    return words[:1].upper() + words[1:]


def a(words):
    return ('an ' if words[:1].lower() in 'aeiou' else 'a ') + words


def moment(when):
    """2027-01-31 09:30:00 as people say it: 31 Jan 2027, 09:30"""
    months = 'Jan Feb Mar Apr May Jun Jul Aug Sep Oct Nov Dec'.split()
    when = str(when)
    try:
        return str(int(when[8:10])) + ' ' + months[int(when[5:7]) - 1] + ' ' + when[:4] + (', ' + when[11:16] if len(when) > 10 else '')
    except (ValueError, IndexError):
        return when


def document(title, body, menu='', small=False):
    """A whole page; menu is the head of the app, when the page is part of one."""
    return ('<!doctype html><html lang="en"><head><meta charset="utf-8"><meta name="viewport" content="width=device-width, initial-scale=1">'
            '<title>' + text(title) + '</title><style>' + STYLE + '</style></head><body>' + menu
            + '<main' + (' class="small"' if small else '') + '><h1>' + text(title) + '</h1>' + body + '</main></body></html>')


def note(said, bad=False):
    """What just happened; a screen reader says it too."""
    if not said:
        return ''
    return '<p class="said' + (' no" role="alert">' if bad else '" role="status">') + text(said) + '</p>'


def head(links, here='', who=''):
    """The brand, who is there, and the way to every page. links: (address, words)"""
    out = '<header><div><span class="brand">' + text(BRAND) + '</span>' + who + '<nav aria-label="Pages">'
    for address, words in links:
        at = ' class="here" aria-current="page"' if address == here else ''
        out += '<a href="/' + address + '/"' + at + '>' + text(capital(words)) + '</a>'
    return out + '</nav></div></header>'


class Column:
    """One value of a thing. kind: text, long, choice or number."""

    def __init__(self, name, label, kind, typed=True, low=None, high=None, places=0, choices=None):
        self.name = name
        self.label = label
        self.kind = kind
        self.typed = typed          # given by a person when the thing is added
        self.low = low              # the least and the most: of letters for a text
        self.high = high
        self.places = places
        self.choices = choices or {}

    def shown(self, value):
        if self.kind == 'choice':
            return self.choices.get(value, str(value))
        if self.kind == 'number':
            return figure(value, self.places)
        return str(value)

    def field(self, value):
        """The input: its kind and its limits are those of the value."""
        name, held = text(self.name), text(value)
        need = ' required' if self.kind != 'text' and self.kind != 'long' or self.low else ''
        out = '<div class="field"><label>' + text(self.label)
        if self.kind == 'choice':
            out += '<select name="' + name + '">'
            for number, word in self.choices.items():
                out += '<option value="' + str(number) + '"' + (' selected' if str(number) == str(value) else '') + '>' + text(word) + '</option>'
            out += '</select>'
        elif self.kind == 'long':
            out += '<textarea name="' + name + '" rows="3" maxlength="' + str(self.high) + '"' + need + '>' + held + '</textarea>'
        elif self.kind == 'number':
            step = '1' if not self.places else '0.' + '0' * (self.places - 1) + '1'
            limits = '' if self.low is None else ' min="' + str(self.low) + '" max="' + str(self.high) + '"'
            out += ('<input type="number" inputmode="' + ('decimal' if self.places else 'numeric') + '" name="' + name + '"' + limits
                    + ' step="' + step + '"' + need + ' value="' + held + '">')
        else:
            kind = 'email' if 'email' in self.name else 'tel' if 'phone' in self.name else 'text'
            out += '<input type="' + kind + '" name="' + name + '" maxlength="' + str(self.high) + '"' + need + ' value="' + held + '">'
        return out + '</label></div>'


    def small(self):
        """The number of an action, beside its button."""
        step = '1' if not self.places else '0.' + '0' * (self.places - 1) + '1'
        limits = '' if self.low is None else ' min="' + str(self.low) + '" max="' + str(self.high) + '"'
        return ('<input type="number" inputmode="' + ('decimal' if self.places else 'numeric') + '" name="value" aria-label="' + text(self.label)
                + '" placeholder="' + text(self.label) + '"' + limits + ' step="' + step + '" required>')


class Owner:
    """What a thing belongs to: picked by its name, and shown by it."""

    def __init__(self, key, slot, one, plural, title, rules=(), act=None):
        self.key = key              # the field of the form
        self.slot = slot            # the attribute of the list
        self.one = one
        self.plural = plural
        self.title = title          # the value that names it, or None
        self.rules = rules          # (field, must, value): what it must be for a new thing
        self.act = act              # (action, number): what a new thing does to it

    def fits(self, thing):
        """Could a new thing be added to it now?"""
        if getattr(thing, 'closed', ''):
            return False
        for field, must, value in self.rules:
            held = getattr(thing, field)
            if not {'is': held == value, 'not': held != value, 'over': held <= value, 'under': held >= value}[must]:
                return False
        return self.act is None or useful(thing, self.act[0], self.act[1])

    def above(self, store):
        """The list it is in, as this person has it; None when they may not see it."""
        above = store.above(self.slot) if hasattr(store, 'above') else getattr(store, self.slot)
        return above if may(above, 'see') else None

    def words(self, number, thing):
        name = str(getattr(thing, self.title)) if self.title else ''
        return name.strip() or self.one + ' ' + str(number)

    def name(self, store, number):
        above = self.above(store)
        if above is not None:
            try:
                if self.title and hasattr(above, 'named'):
                    return str(above.named(number, self.title)).strip() or self.one + ' ' + str(number)
                return self.words(number, above.get(number))
            except RuleBroken:
                pass
        return self.one + ' ' + str(number)

    def field(self, store, value):
        out = '<div class="field"><label>' + text(capital(self.one))
        above = self.above(store) if store is not None else None
        things = [] if above is None else [(n, t) for n, t in above.all() if self.fits(t) or str(n) == str(value)]
        if above is None or len(things) > MOST_CHOICES:
            out = '<div class="field"><label>Number of the ' + text(self.one)
            return out + '<input type="number" inputmode="numeric" name="' + self.key + '" min="1" required value="' + text(value) + '"></label></div>'
        out += '<select name="' + self.key + '" required><option value="">Choose ' + text(a(self.one)) + '</option>'
        names = [self.words(n, t) for n, t in things]
        for (number, thing), name in zip(things, names):
            # two of one name are told apart by their numbers
            more = ' (' + str(number) + ')' if names.count(name) > 1 else ''
            out += '<option value="' + str(number) + '"' + (' selected' if str(number) == str(value) else '') + '>' + text(name + more) + '</option>'
        return out + '</select></label></div>'


def may(store, op):
    """A list without a log on lets everybody do everything."""
    return store.may(op) if hasattr(store, 'may') else True


def useful(thing, action, values):
    """Would this action be done now, and change something? It is tried on a copy."""
    trial = copy.copy(thing)
    before = dict(vars(trial))
    try:
        getattr(trial, action)(*values)
    except RuleBroken:
        return False
    return vars(trial) != before


def number_of(said):
    try:
        return float(said) if '.' in said else int(said)
    except ValueError:
        raise RuleBroken("a number is needed, not '" + said + "'")


class Page:
    """The page of one list. What it shows is said in x_web.py."""

    def __init__(self, title, one, plural, columns, **more):
        self.title = title
        self.one = one
        self.plural = plural
        self.columns = columns
        self.signed = more.get('signed', False)        # the list must be one person's own
        self.ops = more.get('ops', ())                 # add, change, close, remove
        self.owners = more.get('owners', ())
        self.computed = more.get('computed', ())       # worked out, never typed
        self.actions = more.get('actions', ())         # (name, words, the number it is given: a Column, or None)
        self.finds = more.get('finds', False)
        self.only = more.get('only')                   # (field, value): what the page opens with
        self.shows = more.get('shows', ())             # (field, value, words)
        self.totals = more.get('totals', ())           # (field, label, places)
        self.counts = more.get('counts', False)
        self.open_counts = more.get('open_counts', ())
        self.owner_totals = more.get('owner_totals', ())   # (field, label, plural of the parts, places)
        self.parts = more.get('parts', {})             # plural: (the other owner, this one, columns)
        self.stamp = more.get('stamp', False)
        self.due = more.get('due', False)
        self.due_mark = more.get('due_mark', False)
        self.mark = more.get('mark', False)
        self.hide_closed = more.get('hide_closed', False)

    # ---- the form
    def fields(self, values, said='', fixed=(), store=None):
        out = ''.join(owner.field(store, values.get(owner.key, '')) for owner in self.owners if owner.key not in fixed)
        return out + ''.join(column.field(values.get(column.name, '')) for column in self.columns if column.typed)

    def given(self, form):
        """The typed values, as the thing takes them."""
        return [number_of(form.get(column.name, [''])[0]) if column.kind in ('choice', 'number') else form.get(column.name, [''])[0]
                for column in self.columns if column.typed]

    # ---- one thing
    def card(self, store, number, thing, hidden, base, fixed=()):
        marked = (self.mark and store.marked(thing)) or (self.due_mark and store.overdue(number))
        first = self.columns[0]
        title = first.shown(getattr(thing, first.name)).strip() or capital(self.one)
        rest, named = tuple(self.columns[1:]), None
        if first.kind == 'number' and self.owners:
            # 2 is no name: the line of an order is called by its product
            named = self.owners[-1]
            title, rest = capital(named.name(store, getattr(thing, named.one.replace(' ', '_') + '_number'))), tuple(self.columns)
        out = '<li class="marked">' if marked else '<li>'
        out += '<div class="top"><b>' + text(title) + '</b> <small>' + str(number) + '</small>'
        for column in rest:
            if column.kind == 'choice':
                out += ' <span class="tag" title="' + text(column.label) + '">' + text(column.shown(getattr(thing, column.name))) + '</span>'
        if self.due_mark and store.overdue(number):
            out += ' <span class="tag warn">Overdue</span>'
        out += '</div>'
        values = ''
        for column in rest + tuple(self.computed):
            value = column.shown(getattr(thing, column.name))
            if column.kind == 'long' and value.strip():
                out += '<p class="long">' + text(value) + '</p>'
            elif column.kind in ('text', 'number') and value.strip():
                values += '<span><i>' + text(column.label) + '</i> ' + text(value) + '</span>'
        for owner in self.owners:
            # to say to a person that their order is theirs is no news
            if owner.key in fixed or owner is named:
                continue
            held = getattr(thing, owner.one.replace(' ', '_') + '_number')
            values += '<span><i>' + text(capital(owner.one)) + '</i> ' + text(owner.name(store, held)) + '</span>'
        for holder in store.holders:
            address = '/' + holder.plural.replace(' ', '_') + '/?' + urlencode({self.plural: number})
            if self.counts and holder.plural not in self.parts:
                words = str(holder.count_of(number, store.plural)) + ' ' + text(holder.plural)
                values += '<span>' + ('<a href="' + address + '">' + words + '</a>' if base else words) + '</span>'
            for field, label, plural, places in self.owner_totals:
                if holder.plural == plural:
                    total = figure(getattr(holder, 'total_' + field + '_of')(number, store.plural), places)
                    words = 'Total' if len(self.owner_totals) == 1 else 'Total ' + label.lower()
                    values += '<span><i title="' + text(label) + ' of ' + text(plural) + '">' + text(words) + '</i> ' + total + '</span>'
            if holder.plural in self.open_counts:
                values += '<span>' + str(holder.open_count_of(number, store.plural)) + ' open ' + text(holder.plural) + '</span>'
        out += '<div class="values">' + values + '</div>' if values else ''
        when = []
        if self.stamp:
            when.append('Added ' + moment(thing.added))
        if self.due:
            when.append('<span class="due">Due: ' + moment(store.due(number)) + '</span>')
        closed = getattr(thing, 'closed', '')
        if closed:
            when.append('<span class="closed">Closed: ' + moment(closed) + '</span>')
        out += '<p class="meta">' + ' &middot; '.join(when) + '</p>' if when else ''
        for holder in store.holders:
            if holder.plural in self.parts:
                out += self.inside(store, holder, number)
        buttons = '' if closed else self.buttons(store, number, thing, hidden, base)
        return out + ('<div class="do">' + buttons + '</div>' if buttons else '') + '</li>'

    def inside(self, store, holder, number):
        """The parts of a thing, such as the lines of an order, inside it."""
        other, this, columns = self.parts[holder.plural]
        out = ''
        for n, part in holder.of(number, store.plural):
            held = getattr(part, other.one.replace(' ', '_') + '_number')
            out += '<li><span>' + text(other.name(holder, held)) + '</span>'
            for column in columns:
                out += '<span><i>' + text(column.label) + '</i> ' + text(column.shown(getattr(part, column.name))) + '</span>'
            out += '</li>'
        return '<ul class="parts">' + out + '</ul>' if out else ''

    def buttons(self, store, number, thing, hidden, base):
        """Only what this person may do and what would be done now."""
        def button(address, words, more='', kind=''):
            return ('<form method="post" action="' + base + '/' + address + '">' + hidden + '<input type="hidden" name="number" value="' + str(number) + '">'
                    + more + '<button' + kind + '>' + text(words) + '</button></form>')
        out = ''
        for holder in store.holders:
            if holder.plural in self.parts and base and may(holder, 'add') and self.parts[holder.plural][1].fits(thing):
                one = self.parts[holder.plural][0].one
                out += '<a class="button" href="/' + holder.plural.replace(' ', '_') + '/?' + urlencode({self.plural: number}) + '">Add ' + text(a(one)) + '</a>'
        for name, words, given in self.actions:
            least = [] if given is None else [1 if given.low is None else given.low]
            if may(store, name) and useful(thing, name, least):
                out += button('act', words, '<input type="hidden" name="action" value="' + name + '">' + ('' if given is None else given.small()))
        if 'change' in self.ops and may(store, 'change'):
            out += '<a class="button" href="' + base + '/change?number=' + str(number) + '">Change</a>'
        if 'close' in self.ops and may(store, 'close'):
            out += button('close', 'Close', kind=' class="end"')
        if 'remove' in self.ops and may(store, 'remove'):
            out += button('remove', 'Remove', kind=' class="end"')
        return out

    # ---- the page
    def app(self, store, only=True, token=None, base='', menu=''):
        """The page as a WSGI program; base is its address in the app, menu the head of the app."""
        if self.signed and not hasattr(store, 'may'):
            raise TypeError("this page is for the list of one person: Scoped(list, person)")
        token = token or secrets.token_hex(16)
        hidden = '<input type="hidden" name="token" value="' + token + '">'
        fixed = store.fixed() if self.signed else {}

        def page(body):
            return document(self.title, body, menu)

        def home(said='', values=None, find='', show=None, bad=False, of=None):
            rows = store.find(find) if find and self.finds else store.all()
            if self.hide_closed:
                rows = [(n, t) for n, t in rows if not t.closed]
            if self.only and only and show is None:
                rows = [(n, t) for n, t in rows if getattr(t, self.only[0]) == self.only[1]]
            if show is not None:
                wanted = [n for n, t in store.where(show[0], show[1])]
                rows = [(n, t) for n, t in rows if n in wanted]
            held = ''
            adds = 'add' in self.ops and may(store, 'add')
            for owner in self.owners:
                if of and owner.plural in of:
                    number = number_of(of[owner.plural])
                    rows = [(n, t) for n, t in rows if getattr(t, owner.one.replace(' ', '_') + '_number') == number]
                    values = dict({owner.key: number}, **(values or {}))
                    above = owner.above(store)
                    if above is not None and not owner.fits(above.get(number)):
                        adds = False
                    held += '<p class="how">Of ' + text(owner.name(store, number)) + '. <a href="' + base + '/">All</a></p>'
            out = note(said, bad)
            form = ''
            if adds:
                # open when it is asked for, when it was refused, and when there is nothing yet
                form = ('<details class="add"' + (' open' if values or not rows else '') + '><summary>Add ' + text(a(self.one)) + '</summary>'
                        '<form method="post" action="' + base + '/add">' + hidden + self.fields(values or {}, said, fixed, store)
                        + '<button class="main">Add ' + text(a(self.one)) + '</button></form></details>')
            side = held
            if self.finds:
                side += ('<form class="find" method="get" action="' + base + '/" role="search"><input type="search" name="find" aria-label="Find" placeholder="Find" value="' + text(find) + '">'
                         '<button>Find</button></form>')
                if find:
                    side += '<p class="how"><a href="' + base + '/">All</a></p>'
            if self.shows:
                side += '<p class="show"><a href="' + base + '/"' + (' class="here"' if show is None else '') + '>All</a>'
                for field, value, words in self.shows:
                    here = ' class="here"' if show is not None and tuple(show) == (field, value) else ''
                    side += '<a href="' + base + '/?field=' + field + '&amp;value=' + str(value) + '"' + here + '>' + text(words) + '</a>'
                side += '</p>'
            for field, label, places in self.totals:
                side += '<p class="total">Total of ' + text(label) + ': ' + figure(getattr(store, 'total_' + field)(), places) + '</p>'
            side += '<p class="how">' + str(len(rows)) + ' ' + text(self.one if len(rows) == 1 else self.plural) + '</p>'
            side += '<ul class="list">' + ''.join(self.card(store, number, thing, hidden, base, fixed) for number, thing in rows) + '</ul>'
            if not adds:
                return page(out + side)
            return page(out + '<div class="desk">' + form + '<div class="list-side">' + side + '</div></div>')

        def change(number, form, post):
            """The form to change a thing; the message when it was done, or None."""
            if self.signed:
                store.must('change')
            thing = store.get(number)
            values, said = dict(vars(thing)), ''
            if post:
                try:
                    store.change(number, *self.given(form))
                    return None, store.said
                except RuleBroken as broken:
                    said, values = str(broken), {key: value[0] for key, value in form.items()}
            fields = ''.join(column.field(values.get(column.name, '')) for column in self.columns if column.typed)
            return page(note(said, True) + '<form method="post" action="' + base + '/change">' + hidden
                        + '<input type="hidden" name="number" value="' + str(number) + '">' + fields
                        + '<div class="do"><button class="main">Change</button><a class="button" href="' + base + '/">Back</a></div></form>'), ''

        def app(environ, start_response):
            method = environ.get('REQUEST_METHOD', 'GET')
            path = environ.get('PATH_INFO', '/')
            query = {key: value[0] for key, value in parse_qs(environ.get('QUERY_STRING', '')).items()}
            form = {}
            status, done = '200 OK', ''
            if method == 'POST':
                size = int(environ.get('CONTENT_LENGTH') or 0)
                form = parse_qs(environ['wsgi.input'].read(size).decode('utf-8', 'replace'), keep_blank_values=True)
                if not secrets.compare_digest(form.get('token', [''])[0].encode('utf-8'), token.encode('utf-8')):
                    start_response('400 Bad Request', [('Content-Type', 'text/plain; charset=utf-8')])
                    return [b'The form is not from this page. Load the page again.']
                # what this person cannot choose is not taken from the form
                form.update({key: [str(value)] for key, value in fixed.items()})
            number = form.get('number', [query.get('number', '0')])[0]
            try:
                if method == 'GET' and path == '/':
                    show = (query['field'], number_of(query.get('value', ''))) if 'field' in query else None
                    out = home(environ.get('plan42.said', ''), find=query.get('find', ''), show=show, of=query)
                elif method == 'POST' and path == '/add' and 'add' in self.ops:
                    try:
                        store.add(*[number_of(form.get(owner.key, [''])[0]) for owner in self.owners], *self.given(form))
                        done = store.said
                        out = home(done)
                    except RuleBroken as broken:
                        out = home(str(broken), {key: value[0] for key, value in form.items()}, bad=True)
                elif path == '/change' and 'change' in self.ops:
                    out, done = change(int(number), form, method == 'POST')
                    if out is None:
                        out = home(done)
                elif method == 'POST' and path in ('/close', '/remove', '/act'):
                    store.get(int(number))
                    try:
                        if path == '/act':
                            values = [number_of(form['value'][0])] if 'value' in form else []
                            store.act(int(number), form.get('action', [''])[0], *values)
                            done = 'Done.'
                        elif path[1:] in self.ops:
                            (store.close_one if path == '/close' else store.remove)(int(number))
                            done = store.said
                        else:
                            raise RuleBroken("this page cannot do that")
                        out = home(done)
                    except RuleBroken as broken:
                        out = home(str(broken), bad=True)
                else:
                    status = '404 Not Found'
                    out = page('<p>There is no such page.</p>')
            except (RuleBroken, ValueError) as broken:
                status = '404 Not Found'
                out = page(note(str(broken), True) + '<p><a class="button" href="' + base + '/">Back</a></p>')
            headers = [('Content-Type', 'text/html; charset=utf-8')]
            if done:
                # the app answers with the page loaded anew, so that loading it again does nothing twice
                headers.append(('X-Done', done.encode('utf-8').hex()))
            start_response(status, headers)
            return [out.encode('utf-8')]

        app.token = token
        return app
::END

::resource LAYOUT_MD
# The layout of the pages

@HEADER@

look.py draws every page by these rules. They hold for a phone of 360 points wide and for a desk.

1. One column on a phone. From 900 points the form stands beside the list.
2. Nothing is wider than the screen. A row that does not fit (the menu, the filters) scrolls by itself.
3. What is touched is at least 44 points high. Text in an input is 16 points, so that a phone does not zoom.
4. Every input has its label above it, and the kind and limits of its value: a number brings up the number keys.
5. The list comes first. The form to add is folded, and open when there is nothing in the list or when it was refused; then it still holds what was typed.
6. A thing is a card. Its first value is its name. A choice, such as a state, is a tag. An empty value is not shown.
7. What a thing belongs to is picked by name and shown by name, and not by number.
8. The parts of a thing, such as the lines of an order, stand inside it.
9. A button is there only when this person may do it and when it would do something now.
10. What ends a thing (close, remove) stands last and in another colour.
11. What happened is said at the top. A refusal says the rule that was broken, in another colour.
12. After a form the page is loaded anew (in app.py). To load it again does nothing twice.
13. Money has its decimals: 9.50, and not 9.5.
14. Light and dark follow the phone. Everything works with the keyboard and without a script.

To change the look for the whole app: the colours and sizes are at the top of STYLE in look.py.
::END

