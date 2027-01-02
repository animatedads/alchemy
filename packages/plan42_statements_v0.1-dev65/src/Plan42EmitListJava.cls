/* Plan42EmitListJava.cls -- a list of things in Java, kept in a file.

   What is derived: add, change, remove, the actions, find, the totals, where, the
   order, what belongs to what, how many and how much each one has.  A list with a rule
   that this file has no words for is left out whole, and the report says which rule: a
   list that forgets a rule without saying so is worse than none.

   Architecture: Tom Dyer.  Coding: Claude (Opus 5.6), 2 Jan 2027. */

::class P42ListJava public subclass P42ListBase

/* why a list cannot be derived; empty when it can */
::method hinders
  use strict arg c, em, lst
  why = .array~new
  if lst~closable then why~append("a" lst~cls~name "can be closed")
  if lst~due \== .nil then if lst~due~how == "before" | lst~due~how == "after" then why~append("a day that a" lst~cls~name "is due, from a date that is typed")
  if lst~addActs~items > 0 then why~append("an add that sets off an action")
  if lst~closeActs~items + lst~eachActs~items > 0 then why~append("an action that sets off another one")
  if lst~newRules~items + lst~compares~items > 0 then why~append("a rule of a new" lst~cls~name "about what it belongs to")
  if lst~whenRules~items > 0 then why~append("a rule with a condition")
  if lst~clashes~items > 0 then why~append("two in the same slot")
  if lst~copied~items > 0 then why~append("a value that is taken over from what it belongs to")
  if lst~asks~items > 0 then why~append("a question to a known API")
  if self~hooksOf(lst)~items > 0 then why~append("to tell the outside")
  cls = lst~cls
  if self~setsDays(cls) then why~append("a day that an action gives")
  if em~usesThings(cls) | em~hasFees(cls) | em~isBacked(cls) then why~append("its class is left out")
  if cls~base \== "" then why~append("a kind of" cls~base)
  do f over lst~columns
    if f~type \== "text" & \c~ranges~hasIndex(f~name) then why~append("the" f~name "has no limits")
  end
  do act over lst~actions
    if act~cond \== .nil | act~fee \== .nil then why~append("'"act~name"' has a fee or a date")
  end
  return why

/* the lists that are derived; the others are told once */
::method readyLists
  expose ready
  use strict arg c, em
  if ready~isA(.Array) then return ready
  ready = .array~new
  if c~lists~items == 0 then return ready
  left = .set~new
  do lst over self~ownersFirst(c)
    why = self~hinders(c, em, lst)
    do o over lst~owners
      if left~hasIndex(o~plural) then why~append("the list of" o~plural "is left out")
      if o~cls~package \== lst~cls~package then why~append("a" o~cls~name "is in another package")
    end
    if why~items > 0 then do
      left~put(lst~plural)
      em~notes~append("the list of" lst~plural "is left out: not derived in Java yet:" why~toString("L", "; ")".")
    end
    else ready~append(lst)
  end
  if c~guard \== .nil then em~notes~append("the log on and the permissions are not derived in Java. Do not let other people use the Java lists: whoever can run them may do everything.")
  if ready~items > 0 then em~notes~append("the lists have no page in Java: another program uses them.")
  return ready

::method readyFor
  use strict arg c, em, cls
  do lst over self~readyLists(c, em)
    if lst~cls == cls then return lst
  end
  return .nil

::method emit
  use strict arg c, em, out
  dirs = .set~new
  do lst over self~readyLists(c, em)
    dir = ""
    if lst~cls~package \== "" then dir = lst~cls~package"/"
    if \dirs~hasIndex(dir) then do
      dirs~put(dir)
      H = .array~new
      H~append("//" em~header)
      if lst~cls~package \== "" then H~append("package" lst~cls~package";")
      H~append("")
      H~append("/** A list whose things belong to things of another list. */")
      H~append("interface Holder {")
      H~append("    /** How many things belong to this one of the list called plural. */")
      H~append("    int countOf(int number, String plural);")
      H~append("")
      H~append("    String plural();")
      H~append("}")
      out~append(em~file(dir"Holder.java", H))
    end
    out~append(em~file(dir || em~pascal(lst~cls~name)"List.java", self~listLines(c, em, lst)))
    out~append(em~file(dir || em~pascal(lst~cls~name)"ListTest.java", self~testLines(c, em, lst)))
    main = em~pascal(lst~cls~name)"ListTest"
    if lst~cls~package \== "" then main = lst~cls~package"."main
    em~addRun("", "javac" dir || "*.java 2>/dev/null && java -cp ." main "2>/dev/null")
  end

::method str
  use strict arg text
  return '"'text~changeStr("\", "\\")~changeStr('"', '\"')'"'

::method valueLit
  use strict arg f, value
  if f~type == "text" then return self~str(value)
  return value

::method typed
  use strict arg em, lst
  out = ""
  do f over lst~given
    out = out", " || em~jtype(f~type) em~camel(f~name)
  end
  return out

::method names
  use strict arg em, lst
  out = ""
  do f over lst~given
    out = out", " || em~camel(f~name)
  end
  return out

::method listLines
  use strict arg c, em, lst
  cls = lst~cls
  one = em~pascal(cls~name)
  me = one"List"
  n = lst~owners~items
  L = .array~new
  L~append("//" em~header)
  if cls~package \== "" then L~append("package" cls~package";")
  L~append("")
  do line over .array~of("import java.io.IOException;", "import java.math.BigDecimal;", "import java.nio.charset.StandardCharsets;", "import java.nio.file.Files;", "import java.nio.file.Path;", "import java.nio.file.StandardCopyOption;", "import java.util.ArrayList;", "import java.util.List;", "import java.util.Locale;", "import java.util.TreeMap;", "")
    L~append(line)
  end
  L~append("/** The list of" lst~plural". What a rule refuses is an IllegalStateException, and then nothing was changed.")
  L~append(" *  One program at a time uses a file. */")
  L~append("public class" me "implements Holder {")
  L~append("    private final Path path;          // null: the list lasts while the program runs")
  L~append("    private final TreeMap<Integer, "one"> things = new TreeMap<>();")
  L~append("    private int next = 1;")
  L~append('    private String said = "";')
  L~append("    private final List<Holder> holders = new ArrayList<>();")
  if lst~stamp then do
    L~append("    private final TreeMap<Integer, String> stamps = new TreeMap<>();")
    L~append("    /** The clock: a test puts its own in its place. It gives the day and the time as 2027-01-31 12:00:00. */")
    L~append('    java.util.function.Supplier<String> clock = () -> java.time.LocalDateTime.now().format(java.time.format.DateTimeFormatter.ofPattern("yyyy-MM-dd HH:mm:ss"));')
  end
  params = ""
  do k = 1 to n
    o = em~pascal(lst~owners[k]~cls~name)"List"
    L~append("    private final" o self~ownVar(k)";")
    L~append("    private final TreeMap<Integer, Integer>" self~of(k) "= new TreeMap<>();")
    params = params || o self~ownVar(k)", "
  end
  L~append("")
  L~append("    /** path: the file it is kept in, or null. */")
  L~append("    public" me"("params"String path) {")
  L~append("        this.path = path == null ? null : Path.of(path);")
  do k = 1 to n
    L~append("        this."self~ownVar(k) "=" self~ownVar(k)";")
    L~append("        "self~ownVar(k)".hold(this);")
  end
  L~append("        load();")
  L~append("    }")
  L~append("")
  L~append("    /** What happened last, in words. */")
  L~append("    public String said() {")
  L~append("        return said;")
  L~append("    }")
  L~append("")
  L~append("    public String plural() {")
  L~append("        return" self~str(lst~plural)";")
  L~append("    }")
  L~append("")
  L~append("    /** A list that was opened again takes the place of the earlier one. */")
  L~append("    void hold(Holder holder) {")
  L~append("        holders.removeIf(held -> held.plural().equals(holder.plural()));")
  L~append("        holders.add(holder);")
  L~append("    }")
  L~append("")
  L~append("    private static IllegalStateException refuse(String why) {")
  L~append("        return new IllegalStateException(why);")
  L~append("    }")
  do k = 1 to n
    L~append("")
    L~append("   " em~pascal(lst~owners[k]~cls~name)"List" self~ownVar(k)"() {")
    L~append("        return" self~ownVar(k)";")
    L~append("    }")
  end
  /* ---- the file */
  L~append("")
  L~append("    private void load() {")
  L~append("        if (path == null) {")
  L~append("            return;")
  L~append("        }")
  L~append('        Path fresh = Path.of(path + ".new");')
  L~append("        try {")
  L~append("            if (!Files.exists(path) && Files.exists(fresh)) {")
  L~append("                Files.move(fresh, path);          // stopped between the two files: the new one is whole")
  L~append("            }")
  L~append("            if (!Files.exists(path)) {")
  L~append("                return;")
  L~append("            }")
  L~append("            int line = 0;")
  L~append("            for (String text : Files.readAllLines(path, StandardCharsets.UTF_8)) {")
  L~append("                line++;")
  L~append('                String[] parts = text.split("\t", -1);')
  L~append("                try {")
  L~append('                    if (parts[0].equals("next") && parts.length == 2) {')
  L~append("                        next = Integer.parseInt(parts[1]);")
  L~append("                        continue;")
  L~append("                    }")
  count = lst~columns~items + n + 2 + lst~stamp
  L~append("                    if (parts.length !=" count '|| !parts[' || (count - 1) || '].equals(".")) {')
  L~append('                        throw new IllegalArgumentException("not whole");')
  L~append("                    }")
  L~append("                    for (int i = 1; i <" count"; i++) {")
  L~append("                        parts[i] = plain(parts[i]);")
  L~append("                    }")
  L~append("                    int number = Integer.parseInt(parts[0]);")
  do k = 1 to n
    L~append("                    "self~of(k)".put(number, Integer.parseInt(parts["lst~columns~items + k"]));")
  end
  if lst~stamp then do
    L~append("                    java.time.LocalDate.parse(parts["count - 2"].substring(0, 10));")
    L~append("                    stamps.put(number, parts["count - 2"]);")
  end
  L~append("                    things.put(number," one".p42Kept(parts));")
  L~append("                } catch (RuntimeException wrong) {")
  L~append('                    throw refuse("line " + line + " of " + path + " cannot be read: " + wrong.getMessage());')
  L~append("                }")
  L~append("            }")
  L~append("        } catch (IOException wrong) {")
  L~append('            throw refuse("the list of' lst~plural 'could not be read from " + path);')
  L~append("        }")
  L~append("    }")
  L~append("")
  L~append("    /** Written beside the old file, and then put in its place in one step. */")
  L~append("    private void save() {")
  L~append("        if (path == null) {")
  L~append("            return;")
  L~append("        }")
  L~append('        StringBuilder text = new StringBuilder("next\t").append(next).append("\n");')
  L~append("        for (int number : things.keySet()) {")
  L~append("            text.append(number);")
  L~append("            for (String value : things.get(number).p42Values()) {")
  L~append("                text.append('\t').append(coded(value));")
  L~append("            }")
  do k = 1 to n
    L~append("            text.append('\t').append("self~of(k)".get(number));")
  end
  if lst~stamp then L~append("            text.append('\t').append(stamps.get(number));")
  L~append('            text.append("\t.\n");')
  L~append("        }")
  L~append('        Path fresh = Path.of(path + ".new");')
  L~append("        try {")
  L~append("            Files.write(fresh, text.toString().getBytes(StandardCharsets.UTF_8));")
  L~append("            Files.move(fresh, path, StandardCopyOption.REPLACE_EXISTING, StandardCopyOption.ATOMIC_MOVE);")
  L~append("        } catch (IOException wrong) {")
  L~append('            throw refuse("the list of' lst~plural 'could not be written to " + path);')
  L~append("        }")
  L~append("    }")
  L~append("")
  L~append("    /** A text on one line: the tab, the line ends and the mark itself are written with a mark. */")
  L~append("    private static String coded(String text) {")
  L~append('        return text.replace("\\", "\\\\").replace("\t", "\\t").replace("\n", "\\n").replace("\r", "\\r");')
  L~append("    }")
  L~append("")
  L~append("    private static String plain(String text) {")
  L~append("        StringBuilder out = new StringBuilder();")
  L~append("        for (int i = 0; i < text.length(); i++) {")
  L~append("            char sign = text.charAt(i);")
  L~append("            if (sign == '\\' && i + 1 < text.length()) {")
  L~append("                i++;")
  L~append("                char mark = text.charAt(i);")
  L~append("                sign = mark == 't' ? '\t' : mark == 'n' ? '\n' : mark == 'r' ? '\r' : mark;")
  L~append("            }")
  L~append("            out.append(sign);")
  L~append("        }")
  L~append("        return out.toString();")
  L~append("    }")
  /* ---- reading */
  L~append("")
  L~append("    public int count() {")
  L~append("        return things.size();")
  L~append("    }")
  L~append("")
  L~append("    private" one "held(int number) {")
  L~append("        "one "thing = things.get(number);")
  L~append("        if (thing == null) {")
  L~append('            throw refuse("there is no' cls~name '" + number);')
  L~append("        }")
  L~append("        return thing;")
  L~append("    }")
  L~append("")
  L~append("    /** One" cls~name", as a copy: what is done to it does not change the list. */")
  L~append("    public" one "get(int number) {")
  L~append("        return held(number).p42Copy();")
  L~append("    }")
  L~append("")
  order = "the oldest first"
  if lst~order == "newest" then order = "the newest first"
  if wordPos(lst~order, "oldest newest") == 0 then order = "in the order of the" lst~orderField
  L~append("    /** The numbers of every" cls~name"," order". */")
  L~append("    public List<Integer> all() {")
  L~append("        List<Integer> out = new ArrayList<>(things.keySet());")
  select
    when lst~order == "newest" then L~append("        java.util.Collections.reverse(out);")
    when lst~order == "oldest" then nop
    otherwise do
      how = "comparingDouble"
      do f over lst~columns
        if f~name == lst~orderField & f~type == "text" then how = "comparing"
      end
      L~append("        out.sort(java.util.Comparator."how"(number -> things.get(number).get"em~pascal(lst~orderField)"()));")
    end
  end
  L~append("        return out;")
  L~append("    }")
  do k = 1 to n
    o = lst~owners[k]
    L~append("")
    L~append("    /** The number of the" o~cls~name "that a" cls~name "belongs to. */")
    L~append("    public int" self~of(k)"(int number) {")
    L~append("        held(number);")
    L~append("        return" self~of(k)".get(number);")
    L~append("    }")
  end
  L~append("")
  L~append("    /** The numbers of every" cls~name "that belongs to this one of the list called plural. */")
  L~append("    public List<Integer> of(int number, String plural) {")
  L~append("        List<Integer> out = new ArrayList<>();")
  do k = 1 to n
    L~append("        if (plural.equals("self~str(lst~owners[k]~plural)")) {")
    L~append("            for (int each : all()) {")
    L~append("                if ("self~of(k)".get(each) == number) {")
    L~append("                    out.add(each);")
    L~append("                }")
    L~append("            }")
    L~append("            return out;")
    L~append("        }")
  end
  L~append('        throw refuse("a' cls~name 'does not belong to" + " " + plural);')
  L~append("    }")
  L~append("")
  L~append("    public int countOf(int number, String plural) {")
  L~append("        return of(number, plural).size();")
  L~append("    }")
  if lst~stamp then do
    L~append("")
    L~append("    /** The day and the time a" cls~name "was added. */")
    L~append("    public String added(int number) {")
    L~append("        held(number);")
    L~append("        return stamps.get(number);")
    L~append("    }")
  end
  if lst~due \== .nil then do
    days = lst~due~days
    if lst~due~how == "field" then days = "(long) held(number).get"em~pascal(lst~due~field~name)"()"
    L~append("")
    L~append("    /** The day a" cls~name "is due, worked out each time it is read. */")
    L~append("    public String due(int number) {")
    L~append("        return java.time.LocalDate.parse(added(number).substring(0, 10)).plusDays("days").toString();")
    L~append("    }")
    L~append("")
    L~append("    /** True from the day after the day it is due, by the clock of the list. */")
    L~append("    public boolean overdue(int number) {")
    if lst~notDue~items > 0 then do
      test = ""
      do nd over lst~notDue
        test = test "|| held(number).get"em~pascal(nd~field)"() ==" nd~value
      end
      L~append("        if ("test~substr(5)") {")
      L~append("            return false;")
      L~append("        }")
    end
    L~append("        return clock.get().substring(0, 10).compareTo(due(number)) > 0;")
    L~append("    }")
  end
  do tot over lst~totals
    L~append("")
    L~append("    /** The total of the" tot~field~name "of every" cls~name". */")
    L~append("    public double total"em~pascal(tot~field~name)"() {")
    L~append("        return sum"em~pascal(tot~field~name)"(all());")
    L~append("    }")
  end
  sums = .array~new
  do tot over lst~totals
    if \sums~hasItem(tot~field~name) then sums~append(tot~field~name)
  end
  do name over self~kidTotals(lst)
    L~append("")
    L~append("    /** The total of the" name "of every" cls~name "that belongs to this one. */")
    L~append("    public double total"em~pascal(name)"Of(int number, String plural) {")
    L~append("        return sum"em~pascal(name)"(of(number, plural));")
    L~append("    }")
    if \sums~hasItem(name) then sums~append(name)
  end
  do name over sums
    L~append("")
    L~append("    private double sum"em~pascal(name)"(List<Integer> numbers) {")
    L~append("        BigDecimal total = BigDecimal.ZERO;")
    L~append("        for (int number : numbers) {")
    L~append("            total = total.add(BigDecimal.valueOf(things.get(number).get"em~pascal(name)"()));")
    L~append("        }")
    L~append("        return total.doubleValue();")
    L~append("    }")
  end
  if lst~finds~items > 0 then do
    L~append("")
    L~append("    /** The numbers of every" cls~name "that has the text in its" lst~finds~toString("L", " or its ")"; no matter how it is written. */")
    L~append("    public List<Integer> find(String text) {")
    L~append("        String wanted = text.toLowerCase(Locale.ROOT);")
    L~append("        List<Integer> out = new ArrayList<>();")
    L~append("        for (int number : all()) {")
    L~append("            "one "thing = things.get(number);")
    test = ""
    do name over lst~finds
      got = "thing.get"em~pascal(name)"()"
      places = self~shownPlaces(lst, c, name)
      if places >= 0 then got = 'String.format(Locale.ROOT, "%.'places'f",' got")"
      else if places == -2 then got = "new BigDecimal("got").stripTrailingZeros().toPlainString()"
      test = test "||" got".toLowerCase(Locale.ROOT).contains(wanted)"
    end
    L~append("            if ("test~substr(5)") {")
    L~append("                out.add(number);")
    L~append("            }")
    L~append("        }")
    L~append("        return out;")
    L~append("    }")
  end
  showing = lst~shows~union(self~asArray(lst~only))
  if showing~items > 0 then do
    L~append("")
    L~append("    /** The numbers of every" cls~name "where a value is this one. */")
    L~append("    public List<Integer> where(String name, double value) {")
    L~append("        List<Integer> out = new ArrayList<>();")
    L~append("        for (int number : all()) {")
    L~append("            "one "thing = things.get(number);")
    L~append("            double found;")
    L~append("            switch (name) {")
    done = .set~new
    do sw over showing
      if done~hasIndex(sw~field~name) then iterate
      done~put(sw~field~name)
      L~append("                case" self~str(em~snake(sw~field~name))":")
      L~append("                    found = thing.get"em~pascal(sw~field~name)"();")
      L~append("                    break;")
    end
    L~append("                default:")
    L~append('                    throw refuse("the' lst~plural 'are not shown by " + name);')
    L~append("            }")
    L~append("            if (found == value) {")
    L~append("                out.add(number);")
    L~append("            }")
    L~append("        }")
    L~append("        return out;")
    L~append("    }")
  end
  /* ---- changing */
  if self~has(lst, "add") then do
    nums = ""
    do k = 1 to n
      nums = nums"int" self~of(k)"Number, "
    end
    L~append("")
    L~append("    /** A new" cls~name "of the list: gives its number. */")
    L~append("    public int add(" || (nums || self~typed(em, lst)~substr(3))~strip~strip("T", ",")") {")
    L~append("        "one "p42Thing = new" one"("self~names(em, lst)~substr(3)");")
    do k = 1 to n
      L~append("        this."self~ownVar(k)".get("self~of(k)"Number);          // refused when it is not there")
    end
    L~append("        int p42Number = this.next;")
    L~append("        this.next = p42Number + 1;")
    L~append("        this.things.put(p42Number, p42Thing);")
    if lst~stamp then L~append("        this.stamps.put(p42Number, this.clock.get());")
    do k = 1 to n
      L~append("        this."self~of(k)".put(p42Number," self~of(k)"Number);")
    end
    L~append("        try {")
    L~append("            save();")
    L~append("        } catch (RuntimeException p42Wrong) {")
    L~append("            this.things.remove(p42Number);")
    if lst~stamp then L~append("            this.stamps.remove(p42Number);")
    do k = 1 to n
      L~append("            this."self~of(k)".remove(p42Number);")
    end
    L~append("            this.next = p42Number;")
    L~append("            throw p42Wrong;")
    L~append("        }")
    L~append("        this.said =" self~str(self~saying(lst, "add"))";")
    L~append("        return p42Number;")
    L~append("    }")
  end
  if self~has(lst, "change") then do
    L~append("")
    L~append("    /** Other values for one" cls~name"; what nobody types stays as it is. */")
    L~append("    public void change(int p42Number"self~typed(em, lst)") {")
    L~append("        "one "p42Old = held(p42Number);")
    L~append("        put(p42Number, p42Old.p42Changed("self~names(em, lst)~substr(3)"), p42Old);")
    L~append("        this.said =" self~str(self~saying(lst, "change"))";")
    L~append("    }")
  end
  if self~has(lst, "remove") then do
    L~append("")
    L~append("    public void remove(int number) {")
    L~append("        "one "old = held(number);")
    L~append("        for (Holder holder : holders) {")
    L~append("            if (holder.countOf(number, plural()) > 0) {")
    L~append('                throw refuse("the' cls~name '" + number + " still has " + holder.plural());')
    L~append("            }")
    L~append("        }")
    do k = 1 to n
      L~append("        Integer was"k "=" self~of(k)".remove(number);")
    end
    L~append("        things.remove(number);")
    if lst~stamp then L~append("        String added = stamps.remove(number);")
    L~append("        try {")
    L~append("            save();")
    L~append("        } catch (RuntimeException wrong) {")
    L~append("            things.put(number, old);")
    if lst~stamp then L~append("            stamps.put(number, added);")
    do k = 1 to n
      L~append("            "self~of(k)".put(number, was"k");")
    end
    L~append("            throw wrong;")
    L~append("        }")
    L~append("        said =" self~str(self~saying(lst, "remove"))";")
    L~append("    }")
  end
  if lst~actions~items > 0 then do
    L~append("")
    L~append("    /** An action of one" cls~name "of the list; the list keeps what it changed. */")
    L~append("    public void act(int number, String action, double... given) {")
    L~append("        "one "old = held(number);")
    L~append("        "one "thing = old.p42Copy();")
    L~append("        int wanted;")
    L~append("        switch (action) {")
    do act over lst~actions
      args = ""
      do i = 1 to act~args~items
        args = args", given["i - 1"]"
      end
      L~append("            case" self~str(em~camel(act~name))":")
      L~append("                wanted =" act~args~items";")
      L~append("                if (given.length == wanted) {")
      L~append("                    thing."em~camel(act~name)"("args~substr(3)");")
      L~append("                }")
      L~append("                break;")
    end
    L~append("            default:")
    L~append('                throw refuse("a' cls~name 'has no action " + action);')
    L~append("        }")
    L~append("        if (given.length != wanted) {")
    L~append('            throw refuse("the action " + action + " is given " + wanted + " numbers");')
    L~append("        }")
    L~append("        put(number, thing, old);")
    L~append('        said = "Done.";')
    L~append("    }")
  end
  if self~has(lst, "change") | lst~actions~items > 0 then do
    L~append("")
    L~append("    private void put(int number," one "thing," one "old) {")
    L~append("        things.put(number, thing);")
    L~append("        try {")
    L~append("            save();")
    L~append("        } catch (RuntimeException wrong) {")
    L~append("            things.put(number, old);")
    L~append("            throw wrong;")
    L~append("        }")
    L~append("    }")
  end
  L~append("}")
  return L

/* the name of what holds the numbers of the k-th owner */
::method of
  use strict arg k
  if k == 1 then return "ownerOf"
  return "ownerOf"k

/* the values of this list that are added up for each thing it belongs to */
::method kidTotals
  use strict arg lst
  out = .array~new
  do o over lst~owners
    do tot over o~ownerTotals
      if tot~kid == lst & \out~hasItem(tot~field~name) then out~append(tot~field~name)
    end
  end
  return out

/* the lines in the class itself that its list needs */
::method classLines
  use strict arg em, lst
  cls = lst~cls
  one = em~pascal(cls~name)
  L = .array~new
  L~append("")
  L~append("    /* For the list of" lst~plural", and for nobody else. */")
  L~append("    private" one"("one "other) {")
  do f over cls~fields
    L~append("        this."em~camel(f~name) "= other."em~camel(f~name)";")
  end
  L~append("    }")
  L~append("")
  L~append("    "one "p42Copy() {")
  L~append("        return new" one"(this);")
  L~append("    }")
  L~append("")
  L~append("    /** The same thing with other typed values, when they keep to the rules. */")
  L~append("    "one "p42Changed("self~typed(em, lst)~substr(3)") {")
  L~append("        "one "p42Thing = new" one"("self~names(em, lst)~substr(3)");")
  do f over cls~fields
    if f~initial \== .nil then L~append("        p42Thing."em~camel(f~name) "= this."em~camel(f~name)";")
  end
  L~append("        return p42Thing;")
  L~append("    }")
  L~append("")
  L~append("    /** The values as texts, in the order of the file. */")
  L~append("    String[] p42Values() {")
  out = ""
  do f over lst~columns
    if f~type == "text" then out = out", this."em~camel(f~name)
    else out = out", String.valueOf(this."em~camel(f~name)")"
  end
  L~append("        return new String[] {"out~substr(3)"};")
  L~append("    }")
  L~append("")
  L~append("    /** A thing from a line of the file; the first value stands at 1. */")
  L~append("    static" one "p42Kept(String[] line) {")
  args = ""
  sets = .array~new
  k = 0
  do f over lst~columns
    k = k + 1
    value = "line["k"]"
    if f~type \== "text" then value = self~readAs(em, f)"("value")"
    if f~initial == .nil then args = args"," value
    else sets~append("        thing."em~camel(f~name) "=" value";")
  end
  L~append("        "one "thing = new" one"("args~substr(3)");")
  L~appendAll(sets)
  L~append("        return thing;")
  L~append("    }")
  return L

::method readAs
  use strict arg em, f
  if em~jtype(f~type) == "double" then return "Double.parseDouble"
  if em~jtype(f~type) == "int" then return "Integer.parseInt"
  return "Long.parseLong"

/* ---- the derived test */
::method testLines
  use strict arg c, em, lst
  cls = lst~cls
  one = em~pascal(cls~name)
  me = one"List"
  n = lst~owners~items
  T = .array~new
  T~append("//" em~header)
  if cls~package \== "" then T~append("package" cls~package";")
  T~append("")
  T~append("import java.nio.file.Files;")
  T~append("import java.nio.file.Path;")
  T~append("import java.util.List;")
  T~append("")
  T~append("public class" me"Test {")
  T~append("    static int checks = 0;")
  T~append("")
  T~append("    static void check(boolean ok, String what) {")
  T~append("        if (!ok) {")
  T~append('            System.out.println("FAIL " + what);')
  T~append("            System.exit(1);")
  T~append("        }")
  T~append("        checks++;")
  T~append("    }")
  T~append("")
  T~append("    static boolean refused(Runnable action) {")
  T~append("        try {")
  T~append("            action.run();")
  T~append("        } catch (IllegalStateException e) {")
  T~append("            return true;")
  T~append("        }")
  T~append("        return false;")
  T~append("    }")
  T~append("")
  T~append("    static String values("one "thing) {")
  T~append('        return String.join("|", thing.p42Values());')
  T~append("    }")
  T~append("")
  T~append("    public static void main(String[] args) throws Exception {")
  lead = ""
  nums = ""
  do k = 1 to n
    o = lst~owners[k]
    v = self~ownVar(k)
    T~append("        "em~pascal(o~cls~name)"List" v "=" self~memoryList(em, o)";")
    /* the second one has another number than the first, so that they are not taken for each other */
    do k - 1
      T~append("        "self~memoryAdd(em, o, v)";")
    end
    T~append("        int" self~ownNum(k) "=" self~memoryAdd(em, o, v)";")
    lead = lead || v", "
    nums = nums || self~ownNum(k)", "
  end
  ordered = .nil
  T~append('        Path path = Files.createTempDirectory("p42").resolve("kept.txt");')
  T~append("        "me "store = new" me"("lead"path.toString());")
  T~append('        check(store.count() == 0, "a new list is empty");')
  T~append('        check(refused(() -> store.get(1)), "a' cls~name 'that is not there is refused");')
  if self~has(lst, "add") then do
    do i = 1 to 3
      T~append("        int n"i "= store.add("self~args(nums, self~rowOf(lst, lst~rows[i]))");")
    end
    T~append('        check(store.count() == 3 && n1 < n2 && n2 < n3, "three' lst~plural 'were added, each with a number of its own");')
    T~append('        check(store.said().equals('self~str(self~saying(lst, "add"))'), "the list says what happened");')
    select
      when lst~order == "newest" then T~append('        check(store.all().equals(List.of(n3, n2, n1)), "the newest' cls~name 'comes first");')
      when lst~order == "oldest" then T~append('        check(store.all().equals(List.of(n1, n2, n3)), "the oldest' cls~name 'comes first");')
      otherwise do
        got = "store.get(row.get(i)).get"em~pascal(lst~orderField)"()"
        before = "store.get(row.get(i - 1)).get"em~pascal(lst~orderField)"()"
        test = before "<=" got
        do f over lst~columns
          if f~name == lst~orderField & f~type == "text" then test = before".compareTo("got") <= 0"
        end
        T~append("        List<Integer> row = store.all();")
        ordered = .array~of("        for (int i = 1; i < row.size(); i++) {", "            check("test', "the list is in the order of the' lst~orderField'");', "        }")
        T~appendAll(ordered)
      end
    end
    i = 0
    do f over lst~given
      i = i + 1
      T~append("        check("self~same(em, f, "store.get(n2)", lst~rows[2][i])', "the' f~name 'that was added is read back");')
    end
    do f over lst~columns
      if f~initial \== .nil then T~append("        check("self~same(em, f, "store.get(n1)", f~initial)', "a new' cls~name 'starts with a' f~name 'of' f~initial'");')
    end
    if lst~bad \== .nil then T~append("        check(refused(() -> store.add("self~args(nums, self~rowOf(lst, lst~bad))")) && store.count() == 3," self~str("refused, and not in the list:" lst~badText)");")
    k = 0
    do f over lst~given
      k = k + 1
      if f~type \== "text" then iterate
      if f~minLen \== .nil then if f~minLen > 0 then do
        row = lst~rows[1]~copy
        row[k] = "  "
        T~append("        check(refused(() -> store.add("self~args(nums, self~rowOf(lst, row))')), "refused: a' f~name 'of blanks only");')
      end
    end
    do tot over lst~totals
      if \tot~given then iterate
      at = self~placeOf(lst, tot~field)
      T~append("        check(Math.abs(store.total"em~pascal(tot~field~name)"() - ("lst~rows[1][at] "+" lst~rows[2][at] "+" lst~rows[3][at]')) < 1e-9, "the total of the' tot~field~name 'is the sum of the three");')
    end
    do sw over lst~shows~union(self~asArray(lst~only))
      T~append("        check(store.where("self~str(em~snake(sw~field~name))"," sw~value").size() == store.all().stream().filter(x -> store.get(x).get"em~pascal(sw~field~name)"() ==" sw~value').count(), "the' lst~plural 'where the' sw~field~name 'is' sw~word'");')
    end
    if self~has(lst, "change") then do
      T~append("        store.change(n2, "self~rowOf(lst, lst~rows[4])");")
      i = 0
      do f over lst~given
        i = i + 1
        T~append("        check("self~same(em, f, "store.get(n2)", lst~rows[4][i])', "the' f~name 'was changed");')
      end
      T~append("        String held2 = values(store.get(n2));")
      if lst~bad \== .nil then T~append("        check(refused(() -> store.change(n2, "self~rowOf(lst, lst~bad)")) && values(store.get(n2)).equals(held2)," self~str("a change is refused, and changes nothing:" lst~badText)");")
      T~append("        check(refused(() -> store.change(n3 + 50, "self~rowOf(lst, lst~rows[4])')) && store.count() == 3, "a' cls~name 'that is not there cannot be changed");')
    end
    m = 0
    do act over lst~actions
      if act~args~items > 1 then iterate
      m = m + 1
      value = ""
      if act~args~items == 1 then value = ", 1"
      T~append("        int a"m "= store.add("self~args(nums, self~rowOf(lst, lst~rows[1]))");")
      T~append("        "one "one"m "= store.get(a"m");")
      T~append("        boolean alone"m "= refused(() -> one"m"."em~camel(act~name)"("value~substr(3)"));")
      T~append("        boolean no"m "= refused(() -> store.act(a"m"," self~str(em~camel(act~name))value"));")
      T~append("        check(no"m "== alone"m "&& values(store.get(a"m")).equals(values(one"m')), "'act~name': the list keeps what the action changed, and nothing when it is refused");')
      T~append("        check(refused(() -> store.act(a"m "+ 50," self~str(em~camel(act~name))value')), "'act~name 'on a' cls~name 'that is not there is refused");')
      if act~args~items == 1 then T~append("        check(refused(() -> store.act(a"m"," self~str(em~camel(act~name))')), "'act~name 'without its number is refused");')
    end
    if lst~actions~items > 0 then T~append('        check(refused(() -> store.act(n2, "nosuchaction")), "an action that a' cls~name 'does not have is refused");')
    do name over lst~finds
      at = 0
      k = 0
      do f over lst~given
        k = k + 1
        if f~name == name then at = k
      end
      if at == 0 then iterate
      T~append("        check(store.find("self~str(self~partOf(lst~rows[3][at])~upper)').contains(n3), "a' cls~name 'is found by a part of its' name'");')
      T~append('        check(store.find("no such text anywhere").isEmpty(), "nothing is found when no' cls~name 'has the text");')
    end
    do k = 1 to n
      o = lst~owners[k]
      wrong = ""
      do j = 1 to n
        wrong = wrong || self~ownNum(j) || copies(" + 50", j == k)", "
      end
      T~append("        check(refused(() -> store.add("self~args(wrong, self~rowOf(lst, lst~rows[1]))')), "a' cls~name 'cannot belong to a' o~cls~name 'that is not there");')
      T~append("        check(store.countOf("self~ownNum(k) "+ 50," self~str(o~plural)') == 0, "a' o~cls~name 'that is not there has no' lst~plural'");')
      T~append("        check(store.countOf("self~ownNum(k)"," self~str(o~plural)') == store.count(), "every' cls~name 'of the' o~cls~name 'is found by its number");')
      if self~has(o, "remove") then T~append("        check(refused(() ->" self~ownVar(k)".remove("self~ownNum(k)')), "a' o~cls~name 'that still has' lst~plural 'cannot be removed");')
      do tot over o~ownerTotals
        if tot~kid \== lst then iterate
        T~append("        double every"k || em~pascal(tot~field~name) "= store.all().stream().mapToDouble(x -> store.get(x).get"em~pascal(tot~field~name)"()).sum();")
        T~append("        check(Math.abs(store.total"em~pascal(tot~field~name)"Of("self~ownNum(k)"," self~str(o~plural)") - every"k || em~pascal(tot~field~name)') < 1e-6, "the total of the' tot~field~name 'of one' o~cls~name'");')
      end
    end
    if n > 0 then T~append('        check(refused(() -> store.countOf(nO, "no such list")), "a' cls~name 'belongs to no list of that name");')
    if lst~stamp then do
      row1 = self~args(nums, self~rowOf(lst, lst~rows[1]))
      T~append('        String[] day = {"2027-01-02 03:04:05"};')
      T~append("        java.util.function.Supplier<String> real = store.clock;")
      T~append("        store.clock = () -> day[0];")
      T~append("        int nS = store.add("row1");")
      T~append('        check(store.added(nS).equals("2027-01-02 03:04:05"), "the day and the time it was added are remembered");')
      if lst~due \== .nil then do
        d = lst~due
        T~append('        check(store.due(nS).equals("'d~dueOn[1]'"), "added on' d~addedOn[1]', due' d~sample 'days after:' d~dueOn[1]'");')
        T~append('        day[0] = "'d~dueOn[1] '23:59:59";')
        T~append('        check(!store.overdue(nS), "on the day it is due a' cls~name 'is not overdue");')
        T~append('        day[0] = "'d~after '00:00:00";')
        T~append('        check(store.overdue(nS), "the day after, it is overdue");')
        do nd over lst~notDue
          T~append("        {")
          T~append("            "one "done = store.get(nS);")
          T~append('            check(store.overdue(nS) == (done.get'em~pascal(nd~field)'() !=' nd~value'), "a' cls~name 'is not overdue when the' nd~field 'is' nd~word'");')
          T~append("        }")
        end
        T~append('        day[0] = "'d~addedOn[2] '23:59:59";')
        T~append("        int nY = store.add("row1");")
        T~append('        check(store.due(nY).equals("'d~dueOn[2]'"), "added on the last day of a year, due' d~sample 'days after:' d~dueOn[2]'");')
      end
      if self~has(lst, "change") then do
        T~append('        day[0] = "2028-01-01 00:00:00";')
        T~append("        store.change(nS, "self~rowOf(lst, lst~rows[2])");")
        T~append('        check(store.added(nS).equals("2027-01-02 03:04:05"), "a change leaves the day it was added");')
      end
      T~append("        store.clock = real;")
      T~append('        check(store.added(store.add('row1')).matches("20[0-9]{2}-[0-9]{2}-[0-9]{2} [0-9:]{8}"), "the day and the time come from the machine");')
    end
    f1 = self~firstGiven(lst)
    if f1~type == "text" & lst~given~items > 0 then if f1~maxLen \== .nil then if f1~maxLen >= 7 then do
      row = self~rowOf(lst, lst~rows[1])
      parse var row . ", " rest
      if lst~given~items == 1 then rest = ""
      else rest = ", "rest
      T~append('        store.add('nums'"a\tb\\c\nd"'rest'); // a tab, the mark and a line end in a text')
    end
    if ordered~isA(.Array) then do
      T~append("        row = store.all();          // the first row was added again in the meantime")
      T~appendAll(ordered)
    end
    /* the file */
    T~append("        StringBuilder before = new StringBuilder();")
    T~append("        for (int number : store.all()) {")
    T~append("            before.append(number).append(values(store.get(number)))"self~ownersShown(n, "store", lst~stamp)";")
    T~append("        }")
    T~append("        "me "again = new" me"("lead"path.toString());")
    T~append("        StringBuilder after = new StringBuilder();")
    T~append("        for (int number : again.all()) {")
    T~append("            after.append(number).append(values(again.get(number)))"self~ownersShown(n, "again", lst~stamp)";")
    T~append("        }")
    T~append('        check(before.toString().equals(after.toString()) && again.count() > 2, "the list is read back from the file as it was");')
    T~append("        int last = again.all().stream().mapToInt(x -> x).max().getAsInt();")
    T~append("        check(again.add("self~args(nums, self~rowOf(lst, lst~rows[1]))') > last, "a number is not used twice, also after the program stopped");')
    if self~has(lst, "remove") then do
      T~append("        int all = again.count();")
      T~append("        again.remove(n1);")
      T~append('        check(again.count() == all - 1 && refused(() -> again.get(n1)) && refused(() -> again.remove(n1)), "one' cls~name 'is removed, once");')
    end
    T~append("        // a file that cannot be written: the list stays as it was")
    T~append('        'me 'lost = new' me"("lead'path.resolveSibling("no such folder").resolve("x.txt").toString());')
    T~append("        check(refused(() -> lost.add("self~args(nums, self~rowOf(lst, lst~rows[1]))')) && lost.count() == 0, "what cannot be written is not in the list");')
    T~append("        // a file that was cut off is not read as if it were whole")
    T~append("        byte[] whole = Files.readAllBytes(path);")
    T~append("        Files.write(path, java.util.Arrays.copyOf(whole, whole.length - 3));")
    T~append("        check(refused(() -> new" me"("lead'path.toString())), "a file that is cut off is refused");')
  end
  T~append("        Files.deleteIfExists(path);")
  T~append("        Files.deleteIfExists(path.getParent());")
  T~append('        System.out.println("PASS java list: " + checks + " checks");')
  T~append("    }")
  T~append("}")
  return T

::method ownersShown
  use strict arg n, store, stamped
  out = ""
  if stamped then out = ".append("store".added(number))"
  do k = 1 to n
    out = out".append('/').append("store"."self~of(k)"(number))"
  end
  return out

/* owners and typed values, with a comma only where one belongs */
::method args
  use strict arg nums, row
  return (nums || row)~strip~strip("T", ",")

::method rowOf
  use strict arg lst, values
  out = ""
  i = 0
  do f over lst~given
    i = i + 1
    out = out", " || self~valueLit(f, values[i])
  end
  return out~substr(3)

::method placeOf
  use strict arg lst, field
  k = 0
  do g over lst~given
    k = k + 1
    if g == field then return k
  end
  return 0

::method same
  use strict arg em, f, thing, value
  got = thing".get"em~pascal(f~name)"()"
  if f~type == "text" then return got".equals("self~str(value)")"
  return got "==" value

::method memoryList
  use strict arg em, o
  out = ""
  do oo over o~owners
    out = out || self~memoryList(em, oo)", "
  end
  return "new" em~pascal(o~cls~name)"List("out"null)"

/* one thing in an owner's list; what that one belongs to is not reachable from here, so such a list is handed in */
::method memoryAdd
  use strict arg em, o, var
  nums = ""
  k = 0
  do oo over o~owners
    k = k + 1
    nums = nums || self~memoryAdd(em, oo, var"."self~ownVar(k)"()")", "
  end
  return var".add("self~args(nums, self~rowOf(o, o~rows[1]))")"

::requires "Plan42EmitList.cls"
