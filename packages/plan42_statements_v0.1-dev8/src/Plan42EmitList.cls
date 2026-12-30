/* Plan42EmitList.cls -- a list of things and its storage, by language.

   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).

   One fact ("I keep a list of cats", "The list is kept") gives a different
   storage in each language, each the usual one where that language lives:
     python3   a SQL table (sqlite3 from the standard library), and the same
               table as MySQL text in schema_mysql.sql; a web page when the
               screen shows the list
     oorexx    a file, one line for each thing
     rpg3      records: a physical file with a key, and a subfile on the screen
   The emitter of the language calls the class here at the end of its emit. */

::class P42ListBase public
::method module_version
  return "0.1-dev8"

::method module_lastChanged
  return "2026-12-30"

::method label
  use arg cls, name
  do lf over cls~layout
    if lf~what == "label" & lf~name == name then return lf~text
  end
  return name~left(1)~upper || name~substr(2)

::method title
  use arg lst
  do lf over lst~cls~layout
    if lf~what == "title" then return lf~text
  end
  return "List of" lst~plural

/* the least and the most letters of a text; 0 for a value that is no text */
::method least
  use arg f
  if f~type \== "text" then return 0
  if f~minLen == .nil then return 0
  return f~minLen

::method most
  use arg f
  if f~type \== "text" then return 0
  if f~maxLen == .nil then return 0
  return f~maxLen

::method has
  use arg lst, op
  return lst~ops~hasItem(op)

/* ------------------------------------------------------------------ python3 */
::class P42ListPython public subclass P42ListBase

::method lit
  use arg f, value
  if f~type == "text" then return '"'value'"'
  return value

::method row
  use arg lst, values
  out = ""
  sep = ""
  i = 0
  do f over lst~given
    i = i + 1
    out = out || sep || self~lit(f, values[i])
    sep = ", "
  end
  return out

::method sqlType
  use arg f, c, mysql
  if f~type == "text" then do
    if mysql & f~maxLen > 255 then return "TEXT"
    return "VARCHAR("f~maxLen")"
  end
  if c~ranges~hasIndex(f~name) then do
    v = c~ranges[f~name]
    if v~places > 0 then return "DECIMAL("v~width - 1","v~places")"
    return "INTEGER"
  end
  if f~type == "whole" | f~type == "int32" then return "INTEGER"
  if f~type == "int64" then return "BIGINT"
  return "DOUBLE PRECISION"

::method emit
  use arg c, em, out
  do lst over c~lists
    cls = lst~cls
    dir = ""
    if cls~package \== "" then dir = cls~package"/"
    one = em~pascal(cls~name)
    mod = em~snake(cls~name)
    table = em~snake(lst~plural)
    listName = one"List"
    cols = ""
    marks = ""
    sep = ""
    do f over lst~columns
      cols = cols || sep || em~snake(f~name)
      marks = marks || sep"?"
      sep = ", "
    end
    params = ""
    sep = ""
    sets = ""
    do f over lst~given
      params = params || sep || em~snake(f~name)
      sets = sets || sep || em~snake(f~name) "= ?"
      sep = ", "
    end
    order = "number"
    if lst~order == "newest" then order = "number DESC"
    else if lst~order == "field" then order = em~snake(lst~orderField)", number"

    /* the table, in two dialects */
    do mysql over .array~of(.false, .true)
      S = .array~new
      S~append("--" em~header)
      S~append("-- line" lst~line": a list of" lst~plural)
      S~append("CREATE TABLE IF NOT EXISTS" table "(")
      if mysql then S~append("  number BIGINT UNSIGNED NOT NULL AUTO_INCREMENT PRIMARY KEY,")
      else S~append("  number INTEGER PRIMARY KEY AUTOINCREMENT,")
      n = 0
      do f over lst~columns
        n = n + 1
        comma = ","
        if n == lst~columns~items then comma = ""
        S~append("  "em~snake(f~name) self~sqlType(f, c, mysql) "NOT NULL"comma)
      end
      if mysql then S~append(") ENGINE=InnoDB DEFAULT CHARSET=utf8mb4;")
      else S~append(");")
      if mysql then out~append(em~file(dir"schema_mysql.sql", S))
      else out~append(em~file(dir"schema.sql", S))
      made = .array~new
      do line over S
        if \line~abbrev("--") then made~append(line~strip)
      end
      if mysql then createMy = made
      else create = made
    end

    L = .array~new
    L~append('"""Package' cls~package': the list of' lst~plural', in a SQL table.')
    L~append("")
    L~append(em~header)
    L~append('"""')
    L~append("import sqlite3")
    L~append("")
    L~append("from rule_broken import RuleBroken")
    L~append("from" mod "import *")
    L~append("")
    L~append("")
    L~append("class" listName":")
    L~append('    """The same list on two databases: sqlite3 in a file of this machine, or a')
    L~append("    MySQL server (on_mysql= the arguments of mysql.connector.connect). On the estate")
    L~append('    the MySQL server is Ringer, the MySQL front of NoSQLServer."""')
    L~append("")
    place = '":memory:"'
    if lst~kept then place = '"'table'.db"'
    L~append("    def __init__(self, path="place", on_mysql=None):")
    L~append("        if on_mysql is None:")
    L~append("            self.mark = '?'")
    L~append("            self.db = sqlite3.connect(path)")
    L~append("            self._run(")
    do line over create
      L~append('                "'line~strip("T", ";")' "')
    end
    L~append("            )")
    L~append("        else:")
    L~append("            import mysql.connector")
    L~append("            self.mark = '%s'")
    L~append("            self.db = mysql.connector.connect(**on_mysql)")
    L~append("            self._run(")
    do line over createMy
      L~append('                "'line~strip("T", ";")' "')
    end
    L~append("            )")
    L~append("        self.db.commit()")
    L~append("")
    L~append("    def _run(self, sql, values=()):")
    L~append('        """One statement; the mark of a value is ? in sqlite3 and %s in MySQL."""')
    L~append("        cursor = self.db.cursor()")
    L~append("        cursor.execute(sql.replace('?', self.mark), values)")
    L~append("        return cursor")
    L~append("")
    L~append("    def close(self):")
    L~append("        self.db.close()")
    L~append("")
    L~append("    def count(self):")
    L~append('        return self._run("SELECT COUNT(*) FROM' table'").fetchone()[0]')
    L~append("")
    L~append("    def _thing(self, row):")
    L~append("        thing =" one".__new__("one")")
    i = 0
    do f over lst~columns
      i = i + 1
      if f~type \== "text" & self~sqlType(f, c, .false)~abbrev("DECIMAL") then L~append("        thing."em~snake(f~name) "= float(row["i"])")
      else L~append("        thing."em~snake(f~name) "= row["i"]")
    end
    L~append("        return thing")
    L~append("")
    L~append("    def get(self, number):")
    L~append('        row = self._run("SELECT number,' cols 'FROM' table 'WHERE number = ?", (number,)).fetchone()')
    L~append("        if row is None:")
    L~append('            raise RuleBroken("there is no' cls~name '" + str(number))')
    L~append("        return self._thing(row)")
    L~append("")
    L~append("    def all(self):")
    L~append('        """Every' cls~name 'with its number, the' lst~order 'first."""')
    L~append('        rows = self._run("SELECT number,' cols 'FROM' table 'ORDER BY' order'").fetchall()')
    L~append("        return [(row[0], self._thing(row)) for row in rows]")
    if self~has(lst, "add") then do
      L~append("")
      L~append("    def add(self," params"):")
      L~append("        thing =" one"("params")")
      values = ""
      do f over lst~columns
        values = values"thing."em~snake(f~name)", "
      end
      L~append('        done = self._run("INSERT INTO' table '('cols') VALUES ('marks')", ('values'))')
      L~append("        self.db.commit()")
      L~append("        return done.lastrowid")
    end
    if self~has(lst, "change") then do
      L~append("")
      L~append("    def change(self, number," params"):")
      L~append("        self.get(number)")
      L~append("        thing =" one"("params")")
      values = ""
      do f over lst~given
        values = values"thing."em~snake(f~name)", "
      end
      L~append('        self._run("UPDATE' table 'SET' sets 'WHERE number = ?", ('values'number))')
      L~append("        self.db.commit()")
    end
    if self~has(lst, "remove") then do
      L~append("")
      L~append("    def remove(self, number):")
      L~append("        self.get(number)")
      L~append('        self._run("DELETE FROM' table 'WHERE number = ?", (number,))')
      L~append("        self.db.commit()")
    end
    out~append(em~file(dir || mod"_list.py", L))
    if lst~shown then self~web(c, em, out, lst)

    /* the test: derived from the same facts */
    T = .array~new
    T~append('"""Test of the list of' lst~plural':' em~header'"""')
    T~append("import os")
    T~append("")
    T~append("from" mod"_list import *")
    T~append("")
    T~append("checks = 0")
    T~append("")
    T~append("")
    T~append("def check(ok, what):")
    T~append("    global checks")
    T~append("    if not ok:")
    T~append('        raise SystemExit("FAIL " + what)')
    T~append("    checks += 1")
    T~append("")
    T~append("")
    T~append("def refused(action, *args):")
    T~append("    try:")
    T~append("        action(*args)")
    T~append("    except RuleBroken:")
    T~append("        return True")
    T~append("    return False")
    T~append("")
    T~append("")
    T~append("def steps(make, wipe):")
    T~append('    """The same steps on each database: make() opens the list, wipe() empties the place."""')
    S = .array~new
    S~append("wipe()")
    S~append("store = make()")
    S~append('check(store.count() == 0, "a new list is empty")')
    f1 = lst~given[1]
    a1 = em~snake(f1~name)
    if self~has(lst, "add") then do
      do n = 1 to 3
        S~append("n"n "= store.add("self~row(lst, lst~rows[n])")")
      end
      S~append('check(store.count() == 3, "three' lst~plural 'were added")')
      S~append('check(n1 < n2 < n3, "each' cls~name 'has a number of its own")')
      select
        when lst~order == "newest" then S~append('check([n for n, t in store.all()] == [n3, n2, n1], "the newest' cls~name 'comes first")')
        when lst~order == "oldest" then S~append('check([n for n, t in store.all()] == [n1, n2, n3], "the oldest' cls~name 'comes first")')
        otherwise do
          fo = em~snake(lst~orderField)
          S~append("shown = [t."fo "for n, t in store.all()]")
          S~append('check(shown == sorted(shown), "the list is in the order of the' lst~orderField'")')
        end
      end
      i = 0
      do f over lst~given
        i = i + 1
        S~append("check(store.get(n2)."em~snake(f~name) "==" self~lit(f, lst~rows[2][i])', "the' f~name 'that was added is read back")')
      end
      do f over lst~columns
        if f~initial \== .nil then S~append("check(store.get(n1)."em~snake(f~name) "==" f~initial', "a new' cls~name 'starts with a' f~name 'of' f~initial'")')
      end
      if lst~bad \== .nil then do
        S~append("check(refused(store.add," self~row(lst, lst~bad)'), "refused:' lst~badText'")')
        S~append('check(store.count() == 3, "a refused' cls~name 'is not in the list")')
      end
      do f over lst~given
        if self~least(f) > 0 then do
          row = lst~rows[1]~copy
          k = 0
          do g over lst~given
            k = k + 1
            if g == f then row[k] = "  "
          end
          S~append("check(refused(store.add," self~row(lst, row)'), "refused: a' f~name 'of blanks only")')
        end
      end
      if self~has(lst, "change") then do
        S~append("store.change(n2," self~row(lst, lst~rows[4])")")
        i = 0
        do f over lst~given
          i = i + 1
          S~append("check(store.get(n2)."em~snake(f~name) "==" self~lit(f, lst~rows[4][i])', "the' f~name 'was changed")')
        end
        S~append("check(store.get(n1)."a1 "==" self~lit(f1, lst~rows[1][1])', "the other' lst~plural 'were not changed")')
        if lst~bad \== .nil then do
          S~append("check(refused(store.change, n2," self~row(lst, lst~bad)'), "a change is refused:' lst~badText'")')
          S~append("check(store.get(n2)."a1 "==" self~lit(f1, lst~rows[4][1])', "a refused change changes nothing")')
        end
        S~append("check(refused(store.change, n3 + 50," self~row(lst, lst~rows[4])'), "a' cls~name 'that is not there cannot be changed")')
        S~append('check(store.count() == 3, "a change adds nothing")')
      end
      if self~has(lst, "remove") then do
        S~append("store.remove(n1)")
        S~append('check(store.count() == 2, "one' cls~name 'was removed")')
        S~append('check(refused(store.get, n1), "the removed' cls~name 'is gone")')
        S~append('check(refused(store.remove, n1), "it cannot be removed twice")')
        S~append('check(n3 in [n for n, t in store.all()], "the others stay")')
      end
      S~append("before = [(n, t."a1") for n, t in store.all()]")
      S~append("store.close()")
      S~append("if kept:")
      S~append("    store = make()")
      S~append('    check([(n, t.'a1') for n, t in store.all()] == before, "the list is kept: it is read back as it was")')
      S~append("    n4 = store.add("self~row(lst, lst~rows[1])")")
      S~append('    check(n4 > n3, "a number is not used twice, also after the program stopped")')
      S~append("    store.close()")
      S~append("wipe()")
    end
    do line over S
      T~append("    "line)
    end
    T~append("")
    T~append("")
    T~append("def no_file():")
    T~append("    if os.path.exists(path):")
    T~append("        os.remove(path)")
    T~append("")
    T~append("")
    T~append('path = "test_'table'.db"')
    if lst~kept then do
      T~append("kept = True")
      T~append("steps(lambda:" listName"(path), no_file)")
    end
    else do
      T~append("kept = False")
      T~append("steps(lambda:" listName"(), no_file)")
    end
    T~append('where = "sqlite3"')
    T~append("# the same steps on a MySQL server, when one is named: P42_MYSQL=host:port:database")
    T~append('server = os.environ.get("P42_MYSQL", "")')
    T~append("if server:")
    T~append("    import mysql.connector")
    T~append('    host, port, database = server.split(":")')
    T~append('    link = {"host": host, "port": int(port), "user": os.environ.get("P42_MYSQL_USER", "plan42"), "password": os.environ.get("P42_MYSQL_PASSWORD", "")}')
    T~append("")
    T~append("    def no_table():")
    T~append("        db = mysql.connector.connect(**link)")
    T~append("        cursor = db.cursor()")
    T~append('        cursor.execute("CREATE DATABASE IF NOT EXISTS " + database)')
    T~append('        cursor.execute("USE " + database)')
    T~append('        cursor.execute("DROP TABLE IF EXISTS' table'")')
    T~append("        db.commit()")
    T~append("        db.close()")
    T~append("")
    T~append("    kept = True")
    T~append("    steps(lambda:" listName"(on_mysql=dict(link, database=database)), no_table)")
    T~append('    where = "sqlite3 and MySQL (" + server + ")"')
    T~append('print("PASS python3 list on " + where + ":", checks, "checks")')

    out~append(em~file(dir"test_"mod"_list.py", T))
    em~addRun(dir, "python3 test_"mod"_list.py")
  end

/* the list as a web page: the standard library only (wsgiref) */
::method web
  use arg c, em, out, lst
  cls = lst~cls
  dir = ""
  if cls~package \== "" then dir = cls~package"/"
  one = em~pascal(cls~name)
  mod = em~snake(cls~name)
  title = self~title(lst)
  W = .array~new
  W~append('"""Package' cls~package': the list of' lst~plural 'as a web page.')
  W~append("")
  W~append(em~header)
  W~append("")
  W~append("Run:  python3" mod"_web.py     then open http://127.0.0.1:8000")
  W~append("With MYSQL_HOST set (and MYSQL_PORT, MYSQL_USER, MYSQL_PASSWORD, MYSQL_DATABASE) the")
  W~append("list is on that MySQL server; without it, in a sqlite3 file here.")
  W~append("One user, on this machine only: there is no sign-in.")
  W~append('"""')
  W~append("import html")
  W~append("import secrets")
  W~append("from urllib.parse import parse_qs")
  W~append("")
  W~append("from" mod"_list import *")
  W~append("")
  W~append('TITLE = "'title'"')
  W~append("")
  W~append("")
  W~append("def fields(values, said):")
  W~append('    """The input fields of one' cls~name': the limits of each value are the limits of its field."""')
  W~append('    out = ""')
  i = 0
  do f over lst~given
    i = i + 1
    name = em~snake(f~name)
    lab = self~label(cls, f~name)
    W~append("    value = html.escape(str(values.get('"name"', '')), quote=True)")
    select
      when self~most(f) > 200 then
        W~append('    out += ''<p><label>'lab'<br><textarea name="'name'" rows="4" cols="60" maxlength="'f~maxLen'"'self~need(f)'>'' + value + ''</textarea></label></p>''')
      when f~type == "text" then
        W~append('    out += ''<p><label>'lab'<br><input name="'name'" size="'min(f~maxLen, 60)'" maxlength="'f~maxLen'"'self~need(f)' value="'' + value + ''"></label></p>''')
      otherwise do
        limits = ""
        if c~ranges~hasIndex(f~name) then do
          v = c~ranges[f~name]
          step = 1
          if v~places > 0 then step = "0."copies("0", v~places - 1)"1"
          limits = ' min="'v~low'" max="'v~high'" step="'step'"'
        end
        W~append('    out += ''<p><label>'lab'<br><input type="number" name="'name'"'limits' required value="'' + value + ''"></label></p>''')
      end
    end
  end
  W~append("    return out")
  W~append("")
  W~append("")
  W~append("def number_of(text):")
  W~append("    try:")
  W~append("        return float(text) if '.' in text else int(text)")
  W~append("    except ValueError:")
  W~append('        raise RuleBroken("a number is needed, not ''" + text + "''")')
  W~append("")
  W~append("")
  W~append("def given(form):")
  W~append('    """The typed values, as the' cls~name 'takes them."""')
  W~append("    return [")
  do f over lst~given
    name = em~snake(f~name)
    if f~type == "text" then W~append("        form.get('"name"', [''])[0],")
    else W~append("        number_of(form.get('"name"', [''])[0]),")
  end
  W~append("    ]")
  W~append("")
  W~append("")
  W~append("def make_app(store):")
  W~append("    token = secrets.token_hex(16)")
  W~append("")
  W~append("    def page(body, said=''):")
  W~append("        note = '<p class=""said"">' + html.escape(said) + '</p>' if said else ''")
  W~append("        return ('<!doctype html><html><head><meta charset=""utf-8""><title>' + html.escape(TITLE) + '</title></head>'")
  W~append("                '<body><h1>' + html.escape(TITLE) + '</h1>' + note + body + '</body></html>')")
  W~append("")
  W~append("    def hidden():")
  W~append("        return '<input type=""hidden"" name=""token"" value=""' + token + '"">'")
  W~append("")
  W~append("    def home(said='', values=None):")
  W~append("        body = ''")
  if self~has(lst, "add") then do
    W~append("        body += '<form method=""post"" action=""/add"">' + hidden() + fields(values or {}, said)")
    W~append("        body += '<p><button>Add a" cls~name"</button></p></form>'")
  end
  W~append("        rows = store.all()")
  W~append("        body += '<p>' + str(len(rows)) + ' "lst~plural"</p><ul>'")
  W~append("        for number, thing in rows:")
  W~append("            body += '<li>'")
  i = 0
  do f over lst~columns
    i = i + 1
    name = em~snake(f~name)
    if i == 1 then W~append("            body += '<b>' + html.escape(str(thing."name")) + '</b>'")
    else W~append("            body += ' <span>' + html.escape(str(thing."name")) + '</span>'")
  end
  if self~has(lst, "change") then W~append("            body += ' <a href=""/change?number=' + str(number) + '"">Change</a>'")
  if self~has(lst, "remove") then do
    W~append("            body += ('<form method=""post"" action=""/remove"" style=""display:inline"">' + hidden()")
    W~append("                     + '<input type=""hidden"" name=""number"" value=""' + str(number) + '""><button>Remove</button></form>')")
  end
  W~append("            body += '</li>'")
  W~append("        return page(body + '</ul>', said)")
  W~append("")
  W~append("    def app(environ, start_response):")
  W~append("        method = environ.get('REQUEST_METHOD', 'GET')")
  W~append("        path = environ.get('PATH_INFO', '/')")
  W~append("        query = parse_qs(environ.get('QUERY_STRING', ''))")
  W~append("        form = {}")
  W~append("        status = '200 OK'")
  W~append("        if method == 'POST':")
  W~append("            size = int(environ.get('CONTENT_LENGTH') or 0)")
  W~append("            form = parse_qs(environ['wsgi.input'].read(size).decode('utf-8'), keep_blank_values=True)")
  W~append("            if not secrets.compare_digest(form.get('token', [''])[0], token):")
  W~append("                start_response('400 Bad Request', [('Content-Type', 'text/plain; charset=utf-8')])")
  W~append("                return [b'The form is not from this page. Load the page again.']")
  W~append("        try:")
  W~append("            if method == 'GET' and path == '/':")
  W~append("                text = home()")
  if self~has(lst, "add") then do
    W~append("            elif method == 'POST' and path == '/add':")
    W~append("                try:")
    W~append("                    store.add(*given(form))")
    W~append("                    text = home('Added.')")
    W~append("                except RuleBroken as broken:")
    W~append("                    text = home(str(broken), {k: v[0] for k, v in form.items()})")
  end
  if self~has(lst, "change") then do
    W~append("            elif path == '/change':")
    W~append("                number = int((form if method == 'POST' else query).get('number', ['0'])[0])")
    W~append("                thing = store.get(number)")
    W~append("                said = ''")
    W~append("                values = dict(vars(thing))")
    W~append("                if method == 'POST':")
    W~append("                    try:")
    W~append("                        store.change(number, *given(form))")
    W~append("                        text = home('Changed.')")
    W~append("                        values = None")
    W~append("                    except RuleBroken as broken:")
    W~append("                        said = str(broken)")
    W~append("                        values = {k: v[0] for k, v in form.items()}")
    W~append("                if values is not None:")
    W~append("                    text = page('<form method=""post"" action=""/change"">' + hidden()")
    W~append("                                + '<input type=""hidden"" name=""number"" value=""' + str(number) + '"">'")
    W~append("                                + fields(values, said) + '<p><button>Change</button> <a href=""/"">Back</a></p></form>', said)")
  end
  if self~has(lst, "remove") then do
    W~append("            elif method == 'POST' and path == '/remove':")
    W~append("                store.remove(int(form.get('number', ['0'])[0]))")
    W~append("                text = home('Removed.')")
  end
  W~append("            else:")
  W~append("                status = '404 Not Found'")
  W~append("                text = page('<p>There is no such page.</p>')")
  W~append("        except (RuleBroken, ValueError) as broken:")
  W~append("            status = '404 Not Found'")
  W~append("            text = page('<p><a href=""/"">Back</a></p>', str(broken))")
  W~append("        start_response(status, [('Content-Type', 'text/html; charset=utf-8')])")
  W~append("        return [text.encode('utf-8')]")
  W~append("")
  W~append("    app.token = token")
  W~append("    return app")
  W~append("")
  W~append("")
  W~append('if __name__ == "__main__":')
  W~append("    from wsgiref.simple_server import make_server")
  W~append("    import os")
  W~append("    if os.environ.get('MYSQL_HOST'):")
  W~append("        store =" one"List(on_mysql={'host': os.environ['MYSQL_HOST'], 'port': int(os.environ.get('MYSQL_PORT', '3306')),")
  W~append("                              'user': os.environ.get('MYSQL_USER', '"em~snake(lst~plural)"'), 'password': os.environ.get('MYSQL_PASSWORD', ''),")
  W~append("                              'database': os.environ.get('MYSQL_DATABASE', '"em~snake(self~title(lst))~lower"')})")
  W~append("    else:")
  W~append("        store =" one"List()")
  W~append("    with make_server('127.0.0.1', 8000, make_app(store)) as server:")
  W~append("        print(TITLE + ': http://127.0.0.1:8000')")
  W~append("        server.serve_forever()")
  out~append(em~file(dir || mod"_web.py", W))

  /* the page is tested by calling it, with no socket */
  T = .array~new
  T~append('"""Test of the web page of' lst~plural':' em~header'"""')
  T~append("import io")
  T~append("from urllib.parse import urlencode")
  T~append("")
  T~append("from" mod"_web import *")
  T~append("")
  T~append("checks = 0")
  T~append("")
  T~append("")
  T~append("def check(ok, what):")
  T~append("    global checks")
  T~append("    if not ok:")
  T~append('        raise SystemExit("FAIL " + what)')
  T~append("    checks += 1")
  T~append("")
  T~append("")
  T~append("def call(app, method, path, form=None, query=''):")
  T~append("    body = urlencode(form or {}).encode('utf-8')")
  T~append("    seen = {}")
  T~append("    environ = {'REQUEST_METHOD': method, 'PATH_INFO': path, 'QUERY_STRING': query,")
  T~append("               'CONTENT_LENGTH': str(len(body)), 'wsgi.input': io.BytesIO(body)}")
  T~append("    text = b''.join(app(environ, lambda status, headers: seen.update(status=status))).decode('utf-8')")
  T~append("    return seen['status'], text")
  T~append("")
  T~append("")
  T~append("store =" one"List(':memory:')")
  T~append("app = make_app(store)")
  T~append("status, text = call(app, 'GET', '/')")
  T~append("check(status == '200 OK' and TITLE in text, 'the page shows its title')")
  f1 = lst~given[1]
  if self~has(lst, "add") then do
    form = "{'token': app.token"
    bad = "{'token': app.token"
    i = 0
    do f over lst~given
      i = i + 1
      value = lst~rows[1][i]
      if i == 1 & self~most(f) >= 10 then value = "<b>"value"</b>"
      form = form", '"em~snake(f~name)"': '"value"'"
      if lst~bad \== .nil then bad = bad", '"em~snake(f~name)"': '"lst~bad[i]"'"
    end
    T~append("status, text = call(app, 'POST', '/add'," form"})")
    T~append("check(status == '200 OK' and store.count() == 1, 'a" cls~name "is added from the form')")
    if self~most(f1) >= 10 then T~append("check('<b>"lst~rows[1][1]"' not in text and '&lt;b&gt;' in text, 'typed text is shown as text, not as a part of the page')")
    if lst~bad \== .nil then do
      T~append("status, text = call(app, 'POST', '/add'," bad"})")
      T~append("check(store.count() == 1 and '"lst~badText"' in text, 'the page says why: "lst~badText"')")
    end
    T~append("status, text = call(app, 'POST', '/add'," form~changestr("app.token", "'x'")"})")
    T~append("check(status.startswith('400') and store.count() == 1, 'a form from another page is refused')")
    T~append("number = store.all()[0][0]")
    if self~has(lst, "change") then do
      form = "{'token': app.token, 'number': number"
      i = 0
      do f over lst~given
        i = i + 1
        form = form", '"em~snake(f~name)"': '"lst~rows[4][i]"'"
      end
      T~append("status, text = call(app, 'GET', '/change', query='number=' + str(number))")
      T~append("check(status == '200 OK' and 'Change' in text, 'the page to change a" cls~name "is shown')")
      T~append("status, text = call(app, 'POST', '/change'," form"})")
      T~append("check(str(store.get(number)."em~snake(f1~name)") == '"lst~rows[4][1]"', 'a" cls~name "is changed from the form')")
      T~append("status, text = call(app, 'GET', '/change', query='number=999')")
      T~append("check(status.startswith('404'), 'a" cls~name "that is not there has no page')")
    end
    if self~has(lst, "remove") then do
      T~append("status, text = call(app, 'GET', '/remove', query='number=' + str(number))")
      T~append("check(store.count() == 1, 'a link alone removes nothing: it takes the form')")
      T~append("status, text = call(app, 'POST', '/remove', {'token': app.token, 'number': number})")
      T~append("check(store.count() == 0, 'a" cls~name "is removed from the form')")
    end
  end
  T~append('print("PASS python3 web page:", checks, "checks")')
  out~append(em~file(dir"test_"mod"_web.py", T))
  em~addRun(dir, "python3 test_"mod"_web.py")

::method need
  use arg f
  if f~minLen > 0 then return " required"
  return ""

/* ------------------------------------------------------------------- oorexx */
::class P42ListOoRexx public subclass P42ListBase

::method lit
  use arg f, value
  if f~type == "text" then return '"'value'"'
  return value

::method row
  use arg lst, values
  out = ""
  sep = ""
  i = 0
  do f over lst~given
    i = i + 1
    out = out || sep || self~lit(f, values[i])
    sep = ", "
  end
  return out

::method emit
  use arg c, em, out
  do lst over c~lists
    cls = lst~cls
    dir = ""
    if cls~package \== "" then dir = cls~package"/"
    one = em~pascal(cls~name)
    mod = em~snake(cls~name)
    listName = one"List"
    fileName = em~snake(lst~plural)".txt"
    params = ""
    sep = ""
    do f over lst~given
      params = params || sep || em~camel(f~name)
      sep = ", "
    end
    L = .array~new
    L~append("/*" em~header "*/")
    L~append("/* Package" cls~package": the list of" lst~plural", in a file: one line for each" cls~name",")
    L~append("   its number first, the values with a tab between them. The first line holds the next number. */")
    L~append("")
    L~append("::class" listName "public")
    L~append("")
    L~append("::method init")
    L~append("  expose path things next")
    if lst~kept then L~append('  use arg path = "'fileName'"')
    else L~append('  use arg path = ""')
    L~append("  things = .directory~new")
    L~append("  next = 1")
    L~append('  if path \== "" then self~load')
    L~append("")
    L~append("::method load")
    L~append("  expose path things next")
    L~append("  file = .stream~new(path)")
    L~append('  if file~query("exists") == "" then return')
    L~append('  file~open("read")')
    L~append('  lines = file~arrayIn("L")')
    L~append("  file~close")
    L~append("  do line over lines")
    L~append("    parts = line~makearray(d2c(9))")
    L~append('    if parts[1] == "next" then do')
    L~append("      next = parts[2]")
    L~append("      iterate")
    L~append("    end")
    args = ""
    sep = ""
    i = 1
    places = .directory~new
    do f over lst~columns
      i = i + 1
      places[f~name] = i
    end
    do f over lst~given
      args = args || sep"self~plain(parts["places[f~name]"])"
      sep = ", "
    end
    L~append("    thing = ."one"~new("args")")
    do f over lst~columns
      if f~initial \== .nil then L~append("    thing~"em~camel(f~name) "= parts["places[f~name]"]")
    end
    L~append("    things[parts[1]] = thing")
    L~append("  end")
    L~append("")
    L~append("::method save")
    L~append("  expose path things next")
    L~append('  if path == "" then return')
    L~append("  file = .stream~new(path)")
    L~append('  file~open("write replace")')
    L~append('  file~lineout("next" || d2c(9) || next)')
    L~append("  do number = 1 to next - 1")
    L~append("    if \things~hasIndex(number) then iterate")
    L~append("    thing = things[number]")
    line = "number"
    do f over lst~columns
      if f~type == "text" then line = line "|| d2c(9) || self~coded(thing~"em~camel(f~name)")"
      else line = line "|| d2c(9) || thing~"em~camel(f~name)
    end
    L~append("    file~lineout("line '|| d2c(9) || ".")')
    L~append("  end")
    L~append("  file~close")
    L~append("")
    L~append("/* a text on one line: the tab, the line ends and the mark itself are written with a mark */")
    L~append("::method coded")
    L~append("  use arg text")
    L~append('  return text~changestr("\", "\\")~changestr(d2c(9), "\t")~changestr(d2c(10), "\n")~changestr(d2c(13), "\r")')
    L~append("")
    L~append("::method plain")
    L~append("  use arg text")
    L~append('  out = ""')
    L~append("  do while text \== ''")
    L~append('    parse var text before "\" +1 mark +1 text')
    L~append("    out = out || before")
    L~append("    select")
    L~append('      when mark == "t" then out = out || d2c(9)')
    L~append('      when mark == "n" then out = out || d2c(10)')
    L~append('      when mark == "r" then out = out || d2c(13)')
    L~append("      otherwise out = out || mark")
    L~append("    end")
    L~append("  end")
    L~append("  return out")
    L~append("")
    L~append("::method count")
    L~append("  expose things")
    L~append("  return things~items")
    L~append("")
    L~append("::method get")
    L~append("  expose things")
    L~append("  use arg number")
    L~append('  if \things~hasIndex(number) then raise syntax 93.900 array("there is no' cls~name '"number)')
    L~append("  return things[number]")
    L~append("")
    L~append("/* the numbers of every" cls~name", the" lst~order "first */")
    L~append("::method all")
    L~append("  expose things next")
    L~append("  out = .array~new")
    if lst~order == "newest" then L~append("  do number = next - 1 to 1 by -1")
    else L~append("  do number = 1 to next - 1")
    L~append("    if things~hasIndex(number) then out~append(number)")
    L~append("  end")
    if lst~order == "field" then do
      fo = em~camel(lst~orderField)
      of = .nil
      do f over lst~columns
        if f~name == lst~orderField then of = f
      end
      less = "<"
      if of \== .nil then do
        if of~type == "text" then less = "<<"
      end
      L~append("  /* in the order of the" lst~orderField": an insertion sort that keeps the order of equal ones */")
      L~append("  do i = 2 to out~items")
      L~append("    moving = out[i]")
      L~append("    j = i - 1")
      L~append("    do while j >= 1")
      L~append("      if \(things[moving]~"fo less "things[out[j]]~"fo") then leave")
      L~append("      out[j + 1] = out[j]")
      L~append("      j = j - 1")
      L~append("    end")
      L~append("    out[j + 1] = moving")
      L~append("  end")
    end
    L~append("  return out")
    if self~has(lst, "add") then do
      L~append("")
      L~append("::method add")
      L~append("  expose things next")
      L~append("  use arg" params)
      L~append("  thing = ."one"~new("params")")
      L~append("  number = next")
      L~append("  next = next + 1")
      L~append("  things[number] = thing")
      L~append("  self~save")
      L~append("  return number")
    end
    if self~has(lst, "change") then do
      L~append("")
      L~append("::method change")
      L~append("  expose things")
      L~append("  use arg number," params)
      L~append("  old = self~get(number)")
      L~append("  thing = ."one"~new("params")")
      do f over lst~columns
        if f~initial \== .nil then L~append("  thing~"em~camel(f~name) "= old~"em~camel(f~name))
      end
      L~append("  things[number] = thing")
      L~append("  self~save")
    end
    if self~has(lst, "remove") then do
      L~append("")
      L~append("::method remove")
      L~append("  expose things")
      L~append("  use arg number")
      L~append("  self~get(number)")
      L~append("  things~remove(number)")
      L~append("  self~save")
    end
    L~append("")
    L~append('::requires "'mod'.cls"')
    out~append(em~file(dir || mod"_list.cls", L))

    T = .array~new
    T~append("/* Test of the list of" lst~plural":" em~header "*/")
    T~append("checks = 0")
    if lst~kept then do
      T~append('path = "test_'fileName'"')
      T~append("call SysFileDelete path")
      T~append("store = ."listName"~new(path)")
    end
    else T~append("store = ."listName"~new")
    T~append('call check store~count == 0, "a new list is empty"')
    f1 = lst~given[1]
    a1 = em~camel(f1~name)
    if self~has(lst, "add") then do
      do n = 1 to 3
        T~append("n"n "= store~add("self~row(lst, lst~rows[n])")")
      end
      T~append('call check store~count == 3, "three' lst~plural 'were added"')
      T~append('call check n1 < n2 & n2 < n3, "each' cls~name 'has a number of its own"')
      T~append('shown = store~all~toString("L", " ")')
      select
        when lst~order == "newest" then T~append('call check shown == n3 n2 n1, "the newest' cls~name 'comes first"')
        when lst~order == "oldest" then T~append('call check shown == n1 n2 n3, "the oldest' cls~name 'comes first"')
        otherwise do
          fo = em~camel(lst~orderField)
          less = ">"
          do f over lst~columns
            if f~name == lst~orderField & f~type == "text" then less = ">>"
          end
          T~append("ordered = .true")
          T~append("numbers = store~all")
          T~append("do i = 2 to numbers~items")
          T~append("  if store~get(numbers[i - 1])~"fo less "store~get(numbers[i])~"fo "then ordered = .false")
          T~append("end")
          T~append('call check ordered, "the list is in the order of the' lst~orderField'"')
        end
      end
      i = 0
      do f over lst~given
        i = i + 1
        T~append("call check store~get(n2)~"em~camel(f~name) "==" self~lit(f, lst~rows[2][i])', "the' f~name 'that was added is read back"')
      end
      do f over lst~columns
        if f~initial \== .nil then T~append("call check store~get(n1)~"em~camel(f~name) "=" f~initial', "a new' cls~name 'starts with a' f~name 'of' f~initial'"')
      end
      if lst~bad \== .nil then do
        T~append('call check refused(store, "add",' self~row(lst, lst~bad)'), "refused:' lst~badText'"')
        T~append('call check store~count == 3, "a refused' cls~name 'is not in the list"')
      end
      do f over lst~given
        if f~type == "text" then do
          if f~minLen > 0 then do
            row = lst~rows[1]~copy
            k = 0
            do g over lst~given
              k = k + 1
              if g == f then row[k] = "  "
            end
            T~append('call check refused(store, "add",' self~row(lst, row)'), "refused: a' f~name 'of blanks only"')
          end
        end
      end
      if self~has(lst, "change") then do
        T~append("store~change(n2," self~row(lst, lst~rows[4])")")
        i = 0
        do f over lst~given
          i = i + 1
          T~append("call check store~get(n2)~"em~camel(f~name) "==" self~lit(f, lst~rows[4][i])', "the' f~name 'was changed"')
        end
        T~append("call check store~get(n1)~"a1 "==" self~lit(f1, lst~rows[1][1])', "the other' lst~plural 'were not changed"')
        if lst~bad \== .nil then do
          T~append('call check refused(store, "change", n2,' self~row(lst, lst~bad)'), "a change is refused:' lst~badText'"')
          T~append("call check store~get(n2)~"a1 "==" self~lit(f1, lst~rows[4][1])', "a refused change changes nothing"')
        end
        T~append('call check refused(store, "change", n3 + 50,' self~row(lst, lst~rows[4])'), "a' cls~name 'that is not there cannot be changed"')
        T~append('call check store~count == 3, "a change adds nothing"')
      end
      if self~has(lst, "remove") then do
        T~append("store~remove(n1)")
        T~append('call check store~count == 2, "one' cls~name 'was removed"')
        T~append('call check refused(store, "get", n1), "the removed' cls~name 'is gone"')
        T~append('call check refused(store, "remove", n1), "it cannot be removed twice"')
        T~append('call check store~all~hasItem(n3), "the others stay"')
      end
      if lst~kept then do
        if f1~type == "text" then do
          T~append("/* a text with a tab, a line end and the mark in it comes back as it was */")
          T~append('odd = "a" || d2c(9) || "b\c" || d2c(10) || "d"')
          rowOdd = ""
          sep = ""
          k = 0
          do f over lst~given
            k = k + 1
            if k == 1 then rowOdd = "odd"
            else rowOdd = rowOdd", "self~lit(f, lst~rows[1][k])
          end
          if f1~maxLen >= 7 then T~append("nOdd = store~add("rowOdd")")
        end
        T~append('before = ""')
        T~append("do number over store~all")
        T~append('  before = before number || ":" || store~get(number)~'a1)
        T~append("end")
        T~append("store = ."listName"~new(path)")
        T~append('after = ""')
        T~append("do number over store~all")
        T~append('  after = after number || ":" || store~get(number)~'a1)
        T~append("end")
        T~append('call check after == before, "the list is kept: it is read back from the file as it was"')
        T~append("n4 = store~add("self~row(lst, lst~rows[1])")")
        T~append('call check n4 > n3, "a number is not used twice, also after the program stopped"')
        T~append("call SysFileDelete path")
      end
    end
    T~append('say "PASS oorexx list:" checks "checks"')
    T~append("exit 0")
    T~append("")
    T~append("check: procedure expose checks")
    T~append("  use arg ok, what")
    T~append("  if \ok then do")
    T~append('    say "FAIL" what')
    T~append("    exit 1")
    T~append("  end")
    T~append("  checks = checks + 1")
    T~append("  return")
    T~append("")
    T~append("/* .true when the list refused the message */")
    T~append("::routine refused")
    T~append("  use arg store, message, ...")
    T~append("  signal on syntax")
    T~append("  store~sendWith(message, arg(3, 'A'))")
    T~append("  return .false")
    T~append("syntax:")
    T~append('  if condition("O")~code == 93.900 then return .true')
    T~append('  say "unexpected condition" rc "at line" sigl":" condition("C") condition("D")')
    T~append("  return .false")
    T~append("")
    T~append('::requires "'mod'_list.cls"')
    out~append(em~file(dir"test_"mod"_list.rex", T))
    em~addRun(dir, "rexx test_"mod"_list.rex")
  end

/* --------------------------------------------------------------------- rpg3 */
/* Records: a physical file with a key for the things, one more with a single
   record for the next number and the count, a display file, and an RPG III
   program that works on one record at a time (WRITE, CHAIN, UPDAT, DELET,
   SETGT, READ).  Run as it stands on AlchemyOS4. */
::class P42ListRpg3 public subclass P42ListBase

::method emit
  use arg c, em, out
  do lst over c~lists
    cls = lst~cls
    em~freshNames
    library = "P42"
    if cls~package \== "" then library = cls~package~upper~space(0)~left(10)~strip
    base = cls~name~upper~space(0)~translate("", "_")~space(0)~left(5)~strip
    pf = base"P"
    pfRec = base"PR"
    nf = base"N"
    nfRec = base"NR"
    display = base"LD"
    dRec = base"LR"
    program = base"L"
    do word over .array~of("NUM", "SNUM", "SCNT", "NEXTNO", "CNT", "CHECK", "COUNT")
      em~reserve(word)
    end
    title = self~title(lst)
    /* the columns: a name of six letters, a width, and what RPG III can hold */
    cols = .array~new
    row = 5
    do f over lst~columns
      col = .directory~new
      col~f = f
      col~name = em~short(f~name)
      col~work = em~short("w" || f~name)
      col~given = (f~initial == .nil)
      col~text = (f~type == "text")
      if col~text then do
        col~length = f~maxLen
        if col~length > 256 then do
          col~length = 256
          em~notes~append("list of" lst~plural": '"f~name"' is" f~maxLen "letters in the statements; a character field of RPG III holds 256 at most, so it is 256 here.")
        end
        col~decimals = ""
        col~rows = (col~length + 75) % 76
      end
      else do
        col~decimals = 0
        col~length = 9
        if c~ranges~hasIndex(f~name) then do
          v = c~ranges[f~name]
          col~decimals = v~places
          col~length = em~wholeDigits(v) + v~places
          col~low = v~low
          col~high = v~high
          col~signed = (v~low < 0)
        end
        col~rows = 1
      end
      cols~append(col)
    end

    /* ---- the physical files */
    P = .array~new
    P~append("     A*" em~header)
    P~append("     A* Physical file" pf": one record for each" cls~name".")
    P~append("     A                                      UNIQUE")
    P~append(em~dds("", "R", pfRec, "", "", "", "", "", ""))
    P~append(self~pfField("NUM", 7, 0))
    do col over cols
      P~append(self~pfField(col~name, col~length, col~decimals))
    end
    key = ""
    if lst~order == "newest" then key = "DESCEND"
    P~append(em~dds("", "K", "NUM", "", "", "", "", "", key))
    if lst~order == "field" then em~notes~append("list of" lst~plural": the order of the" lst~orderField "needs a logical file, which AlchemyOS4 does not model; the records come in the order of their numbers.")
    out~append(em~file(library"/"pf".pf", P))
    N = .array~new
    N~append("     A*" em~header)
    N~append("     A* Physical file" nf": one record, the next number and the count.")
    N~append(em~dds("", "R", nfRec, "", "", "", "", "", ""))
    N~append(self~pfField("NEXTNO", 7, 0))
    N~append(self~pfField("CNT", 7, 0))
    out~append(em~file(library"/"nf".pf", N))

    /* ---- the display file */
    D = .array~new
    D~append("     A*" em~header)
    D~append("     A* Display file" display": one" cls~name "at a time, format" dRec".")
    D~append("     A                                      DSPSIZ(24 80 *DS3)")
    D~append(em~dds("", "R", dRec, "", "", "", "", "", ""))
    D~append("     A                                      CA03(03 'Exit')")
    D~append("     A                                      CF05(05 'Show')")
    keys = "F3=Exit F5=Show"
    if self~has(lst, "add") then do
      D~append("     A                                      CF06(06 'Add')")
      keys = keys "F6=Add"
    end
    D~append("     A                                      CF08(08 'Next')")
    keys = keys "F8=Next"
    if self~has(lst, "change") then do
      D~append("     A                                      CF10(10 'Change')")
      keys = keys "F10=Change"
    end
    if self~has(lst, "remove") then do
      D~append("     A                                      CF11(11 'Remove')")
      keys = keys "F11=Remove"
    end
    em~constant(D, "", 1, max(2, (80 - title~length) % 2 + 1), title)
    D~append(em~dds("", "", "", "", "", "", 3, 5, "'Number:'"))
    D~append(em~dds("", "", "SNUM", 7, 0, "B", 3, 24, "EDTCDE(Z)"))
    plural = lst~plural~left(1)~upper || lst~plural~substr(2)
    D~append(em~dds("", "", "", "", "", "", 3, 42, "'"plural":'"))
    D~append(em~dds("", "", "SCNT", 7, 0, "O", 3, 62, "EDTCDE(1)"))
    ind = 40
    do col over cols
      lab = self~label(cls, col~f~name)
      if row + col~rows > 20 then do
        em~notes~append("list of" lst~plural": '"col~f~name"' has no room on the screen of 24 rows; it is kept in the record and not shown.")
        col~row = 0
        iterate
      end
      D~append(em~dds("", "", "", "", "", "", row, 5, "'"lab":'"))
      usage = "O"
      if col~given then usage = "B"
      if col~text then do
        col~row = row + 1
        col~col = 5
        word = ""
        if col~given then word = "CHECK(LC)"
        D~append(em~dds("", "", col~name, col~length, "", usage, row + 1, 5, word))
        row = row + 1 + col~rows + 1
      end
      else do
        col~row = row
        col~col = 24
        code = "EDTCDE(1)"
        if col~signed == .true then code = "EDTCDE(L)"
        D~append(em~dds("", "", col~name, col~length, col~decimals, usage, row, 24, code))
        row = row + 2
      end
      if col~given then do
        ind = ind + 1
        col~ind = ind
        said = ""
        if col~text then do
          if col~f~minLen > 0 then said = em~sentence("the" col~f~name "must be from" col~f~minLen "to" col~length "letters")
          if col~f~minLen > 1 then em~notes~append("list of" lst~plural": an empty '"col~f~name"' is refused; one that is shorter than" col~f~minLen "letters is not refused in RPG III yet.")
        end
        else if col~low \== .nil then said = em~sentence("the" col~f~name "must be from" col~low "to" col~high)
        col~said = said
        if said \== "" then em~constant(D, ind, 22, 2, said)
      end
    end
    noSuch = "There is no" cls~name "with that number"
    em~constant(D, 60, 22, 2, noSuch)
    em~constant(D, 61, 22, 2, "Added")
    em~constant(D, 62, 22, 2, "Changed")
    em~constant(D, 63, 22, 2, "Removed")
    em~constant(D, "", 24, 2, keys)
    out~append(em~file(library"/"display".dspf", D))

    /* ---- the program */
    R = .array~new
    R~append("      *" em~header)
    R~append("      * Program" program": the list of" lst~plural", in the records of" pf". RPG III.")
    R~append("     F"display~left(7)" CF  E                    WORKSTN")
    R~append("     F"pf~left(7)" UF  E           K        DISK                      A")
    R~append("     F"nf~left(7)" UF  E                    DISK                      A")
    off = ""
    do col over cols
      if col~ind \== .nil then off = off || col~ind
    end
    R~append(em~calc("", "EXSR", "COUNT"))
    R~append(em~calc("*IN03", "DOWEQ", "'0'"))
    R~append(em~calc("", "Z-ADD", "CNT", "SCNT"))
    R~append(em~calc("", "EXFMT", dRec))
    do while off \== ""
      R~append(em~calc("", "SETOF", "", "", "", "", off~left(6)))
      off = off~substr(7)
    end
    R~append(em~calc("", "SETOF", "", "", "", "", "406061"))
    R~append(em~calc("", "SETOF", "", "", "", "", "6263"))
    if self~has(lst, "add") then do
      R~append("      * F6: add, with the next number")
      R~append(em~calc("*IN06", "IFEQ", "'1'"))
      R~append(em~calc("", "EXSR", "CHECK"))
      R~append(em~calc("*IN40", "IFEQ", "'0'"))
      R~append(em~calc("1", "CHAIN", nfRec, "", "", "", "52"))
      R~append(em~calc("", "Z-ADD", "NEXTNO", "NUM"))
      do col over cols
        if \col~given then R~append(em~calc("", "Z-ADD", col~f~initial, col~name))
      end
      R~append(em~calc("", "WRITE", pfRec))
      R~append(em~calc("", "ADD", "1", "NEXTNO"))
      R~append(em~calc("", "ADD", "1", "CNT"))
      R~append(em~calc("", "UPDAT", nfRec))
      R~append(em~calc("", "Z-ADD", "NUM", "SNUM"))
      R~append(em~calc("", "SETON", "", "", "", "", "61"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    if self~has(lst, "change") then do
      R~append("      * F10: change the record; the typed values are kept over the read")
      R~append(em~calc("*IN10", "IFEQ", "'1'"))
      R~append(em~calc("", "EXSR", "CHECK"))
      R~append(em~calc("*IN40", "IFEQ", "'0'"))
      do col over cols
        if \col~given then iterate
        if col~text then R~append(em~calc("", "MOVE", col~name, col~work, col~length))
        else R~append(em~calc("", "Z-ADD", col~name, col~work, col~length, col~decimals))
      end
      R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
      R~append(em~calc("*IN50", "IFEQ", "'1'"))
      R~append(em~calc("", "SETON", "", "", "", "", "60"))
      R~append(em~calc("", "END", ""))
      do col over cols
        if \col~given then iterate
        if col~text then R~append(em~calc("", "MOVE", col~work, col~name))
        else R~append(em~calc("", "Z-ADD", col~work, col~name))
      end
      R~append(em~calc("*IN50", "IFEQ", "'0'"))
      R~append(em~calc("", "UPDAT", pfRec))
      R~append(em~calc("", "SETON", "", "", "", "", "62"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    if self~has(lst, "remove") then do
      R~append("      * F11: remove the record with the number")
      R~append(em~calc("*IN11", "IFEQ", "'1'"))
      R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
      R~append(em~calc("*IN50", "IFEQ", "'1'"))
      R~append(em~calc("", "SETON", "", "", "", "", "60"))
      R~append(em~calc("", "ELSE", ""))
      R~append(em~calc("", "DELET", pfRec))
      R~append(em~calc("1", "CHAIN", nfRec, "", "", "", "52"))
      R~append(em~calc("", "SUB", "1", "CNT"))
      R~append(em~calc("", "UPDAT", nfRec))
      do col over cols
        if col~text then R~append(em~calc("", "MOVE", "*BLANKS", col~name))
        else R~append(em~calc("", "Z-ADD", "0", col~name))
      end
      R~append(em~calc("", "SETON", "", "", "", "", "63"))
      R~append(em~calc("", "END", ""))
      R~append(em~calc("", "END", ""))
    end
    R~append("      * F5: show the record with the number")
    R~append(em~calc("*IN05", "IFEQ", "'1'"))
    R~append(em~calc("SNUM", "CHAIN", pfRec, "", "", "", "50"))
    R~append(em~calc("*IN50", "IFEQ", "'1'"))
    R~append(em~calc("", "SETON", "", "", "", "", "60"))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "END", ""))
    R~append("      * F8: the next record of the list; behind the last one, the first")
    R~append(em~calc("*IN08", "IFEQ", "'1'"))
    R~append(em~calc("SNUM", "SETGT", pfRec))
    R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
    R~append(em~calc("*IN51", "IFEQ", "'1'"))
    R~append(em~calc("*LOVAL", "SETLL", pfRec))
    R~append(em~calc("", "READ", pfRec, "", "", "", "    51"))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("*IN51", "IFEQ", "'0'"))
    R~append(em~calc("", "Z-ADD", "NUM", "SNUM"))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "SETON", "", "", "", "", "LR"))
    R~append("      * the record with the next number and the count; made when it is not there")
    R~append(em~calc("COUNT", "BEGSR", ""))
    R~append(em~calc("1", "CHAIN", nfRec, "", "", "", "52"))
    R~append(em~calc("*IN52", "IFEQ", "'1'"))
    R~append(em~calc("", "Z-ADD", "1", "NEXTNO"))
    R~append(em~calc("", "Z-ADD", "0", "CNT"))
    R~append(em~calc("", "WRITE", nfRec))
    R~append(em~calc("", "END", ""))
    R~append(em~calc("", "ENDSR", ""))
    R~append("      * the rules of the given values; the first broken one is said")
    R~append(em~calc("CHECK", "BEGSR", ""))
    do col over cols
      if \col~given | col~said == "" then iterate
      R~append(em~calc("*IN40", "IFEQ", "'0'"))
      if col~text then do
        R~append(em~calc(col~name, "IFEQ", "*BLANKS"))
        R~append(em~calc("", "SETON", "", "", "", "", col~ind"40"))
        R~append(em~calc("", "END", ""))
      end
      else do
        R~append(em~calc(col~name, "IFLT", col~low))
        R~append(em~calc("", "SETON", "", "", "", "", col~ind"40"))
        R~append(em~calc("", "END", ""))
        R~append(em~calc(col~name, "IFGT", col~high))
        R~append(em~calc("", "SETON", "", "", "", "", col~ind"40"))
        R~append(em~calc("", "END", ""))
      end
      R~append(em~calc("", "END", ""))
    end
    R~append(em~calc("", "ENDSR", ""))
    out~append(em~file(library"/"program".rpg", R))

    /* ---- the test, on AlchemyOS4 */
    T = .array~new
    T~append("/* Test of" program", its records in" pf "and its screen" display "on AlchemyOS4:" em~header "*/")
    T~append("signal on syntax")
    T~append('root = SysTempFileName("/tmp/p42-os4-??????")')
    T~append("s = .As400System~new(root)")
    T~append('j = s~newJob("D", "QSECOFR")')
    T~append('made = s~attach(j, "'library'", "'library'")~toString')
    T~append('if made~pos("NOT created") > 0 | made~pos("'program' *PGM") == 0 | made~pos("'pf' *FILE") == 0 then do')
    T~append("  say made")
    T~append('  say "FAIL a file or the program is not created"')
    T~append("  exit 1")
    T~append("end")
    T~append('w = .As400Session~new(s, "DSP01")')
    T~append('ignore = w~send("USER=QSECOFR")')
    T~append('ignore = w~send("CMDLINE=CHGCURLIB' library'")')
    T~append("checks = 0")
    T~append('if w~state == "PROGRAM" then ignore = w~send("F3")')
    T~append('ignore = w~send("CMDLINE=CALL' program'")')
    T~append('call check w~state == "PROGRAM", "the program runs", w')
    T~append('call check count(w) = 0, "a new list is empty", w')
    first = .nil
    do col over cols
      if first == .nil & col~given & col~row > 0 then first = col
    end
    if self~has(lst, "add") & first \== .nil then do
      do n = 1 to 3
        T~append('answer = w~send("'self~typed(lst, cols, lst~rows[n])'; F6")')
        T~append('call check said(w, "Added") & number(w) = 'n', "'cls~name n 'is added and gets the number' n'", w')
      end
      T~append('call check count(w) = 3, "three' lst~plural 'were added", w')
      T~append('answer = w~send("SNUM=2; F5")')
      i = 0
      do col over cols
        if \col~given then do
          if col~row > 0 then T~append('call check shown(w,' col~row',' col~col') =' col~f~initial', "a new' cls~name 'starts with a' col~f~name 'of' col~f~initial'", w')
          iterate
        end
        i = i + 1
        if col~row == 0 then iterate
        if col~text then T~append('call check text(w,' col~row',' col~col',' col~length') == "'lst~rows[2][i]'", "the' col~f~name 'that was added is read back from its record", w')
        else T~append('call check shown(w,' col~row',' col~col') =' lst~rows[2][i]', "the' col~f~name 'that was added is read back from its record", w')
      end
      /* the order of the list, by F8 from the first record */
      T~append('answer = w~send("SNUM=0; F8")')
      T~append('order = number(w)')
      T~append('answer = w~send("F8")')
      T~append('order = order number(w)')
      T~append('answer = w~send("F8")')
      T~append('order = order number(w)')
      if lst~order == "newest" then T~append('call check order == "3 2 1", "the newest' cls~name 'comes first", w')
      else if lst~order == "oldest" then T~append('call check order == "1 2 3", "the oldest' cls~name 'comes first", w')
      else T~append('call check order == "1 2 3", "the records come in the order of their numbers", w')
      /* a broken rule */
      i = 0
      do col over cols
        if \col~given then iterate
        i = i + 1
        if col~row == 0 | col~said == "" then iterate
        row = lst~rows[1]~copy
        if col~text then row[i] = ""
        else row[i] = col~high + 1
        if \col~text then do
          /* a number over the limit may not fit the field at all: the field refuses it then */
          if (col~high + 1)~length > col~length - col~decimals then iterate
        end
        T~append('answer = w~send("'self~typed(lst, cols, row)'; F6")')
        T~append('call check said(w, "'col~said'") & count(w) = 3, "refused, and not in the list:' col~said'", w')
      end
      if self~has(lst, "change") then do
        T~append('answer = w~send("SNUM=2;' self~typed(lst, cols, lst~rows[4])'; F10")')
        T~append('call check said(w, "Changed"), "the' cls~name '2 is changed", w')
        T~append('answer = w~send("SNUM=1; F5")')
        T~append('answer = w~send("SNUM=2; F5")')
        i = 0
        do col over cols
          if \col~given then iterate
          i = i + 1
          if col~row == 0 then iterate
          if col~text then T~append('call check text(w,' col~row',' col~col',' col~length') == "'lst~rows[4][i]'", "the changed' col~f~name 'is in the record", w')
          else T~append('call check shown(w,' col~row',' col~col') =' lst~rows[4][i]', "the changed' col~f~name 'is in the record", w')
        end
        T~append('answer = w~send("SNUM=77;' self~typed(lst, cols, lst~rows[4])'; F10")')
        T~append('call check said(w, "'noSuch'") & count(w) = 3, "a' cls~name 'that is not there cannot be changed", w')
      end
      if self~has(lst, "remove") then do
        T~append('answer = w~send("SNUM=1; F11")')
        T~append('call check said(w, "Removed") & count(w) = 2, "the' cls~name '1 is removed", w')
        T~append('answer = w~send("SNUM=1; F5")')
        T~append('call check said(w, "'noSuch'"), "the removed' cls~name 'is gone", w')
        T~append('answer = w~send("SNUM=1; F11")')
        T~append('call check said(w, "'noSuch'") & count(w) = 2, "it cannot be removed twice", w')
      end
      T~append("/* the records are kept: the program ends, and is called again */")
      T~append("was = count(w)")
      T~append('answer = w~send("F3")')
      T~append('ignore = w~send("CMDLINE=CALL' program'")')
      T~append('call check count(w) = was, "the records are there when the program is called again", w')
      T~append('answer = w~send("SNUM=3; F5")')
      if first~text then T~append('call check text(w,' first~row',' first~col',' first~length') == "'lst~rows[3][1]'", "the' cls~name '3 is read back as it was", w')
      else T~append('call check shown(w,' first~row',' first~col') =' lst~rows[3][1]', "the' cls~name '3 is read back as it was", w')
      T~append('answer = w~send("'self~typed(lst, cols, lst~rows[1])'; F6")')
      T~append('call check number(w) = 4, "a number is not used twice, also after the program ended", w')
    end
    T~append("s~powerDown")
    T~append('say "PASS rpg3 records on AlchemyOS4:" checks "checks"')
    T~append("exit 0")
    T~append("")
    T~append("syntax:")
    T~append('  say "condition" rc "at line" sigl":" condition("C") condition("D")')
    T~append('  say condition("O")~message')
    T~append("  exit 9")
    T~append("")
    T~append("check: procedure expose checks")
    T~append("  use arg ok, what, w")
    T~append("  if \ok then do")
    T~append("    do line over w~screen")
    T~append('      if line~strip \== "" then say line')
    T~append("    end")
    T~append('    say "FAIL" what')
    T~append("    exit 1")
    T~append("  end")
    T~append("  checks = checks + 1")
    T~append("  return")
    T~append("")
    T~append("/* the number that stands in the field of a row */")
    T~append("shown: procedure")
    T~append("  use arg w, row, col")
    T~append('  text = w~screen[row]~substr(col)~word(1)~translate(" ", "_,")~space(0)')
    T~append('  if text~right(1) == "-" then text = "-" || text~left(text~length - 1)')
    T~append('  if text == "" then text = 0')
    T~append("  return text")
    T~append("")
    T~append("number: procedure")
    T~append("  use arg w")
    T~append("  return shown(w, 3, 24)")
    T~append("")
    T~append("count: procedure")
    T~append("  use arg w")
    T~append("  return shown(w, 3, 62)")
    T~append("")
    T~append("/* the text that stands in a field, which can go over more than one row */")
    T~append("text: procedure")
    T~append("  use arg w, row, col, length")
    T~append('  all = ""')
    T~append("  do r = row to 24")
    T~append("    all = all || w~screen[r]~left(80)")
    T~append("  end")
    T~append('  return all~substr(col, length)~translate(" ", "_")~strip')
    T~append("")
    T~append("said: procedure")
    T~append("  use arg w, message")
    T~append("  return w~screen[22]~pos(message) > 0")
    T~append("")
    T~append('::requires "As400System.cls"')
    T~append('::requires "As400Session.cls"')
    out~append(em~file("test_"program~lower"_os4.rex", T))
    em~addRun("", "rexx test_"program~lower"_os4.rex")
  end

::method pfField
  use arg name, length, decimals
  line = "     A" || " "~copies(12) || name~left(10) || " " || length~right(5)
  if decimals == "" then return line"A"
  return line"S" || decimals~right(2)

/* the values of a row, as they are typed into the screen */
::method typed
  use arg lst, cols, values
  out = ""
  sep = ""
  i = 0
  do col over cols
    if \col~given then iterate
    i = i + 1
    if col~row == 0 then iterate
    out = out || sep || col~name"="values[i]
    sep = "; "
  end
  return out
