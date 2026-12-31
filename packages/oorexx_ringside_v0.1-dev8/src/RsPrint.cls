/* RsPrint.cls - pages from a book. It knows nothing of the product or the writer.
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). Only what is proven is printed; the rest is counted at the end. */
::requires "RsBook.cls"
::requires "json.cls"
::class RsPrint public
::method init; expose book sentences pictures; use strict arg book, target, pictures = ""; sentences = target
::method markdown
  expose book sentences pictures
  o = .array~of("#" book~title, "", book~reader, ""); left = 0; nl = "0a"x
  heads = .array~of(.array~of("concept", ""), .array~of("task", ""), .array~of("runbook", ""), .array~of("fact", "What is so, and how to see it"), .array~of("message", "What the messages mean"), .array~of("odd", "Known problems"))
  do h over heads
    first = .true
    do t over book~topics
      if t["kind"] \== h[1] then iterate; if t["state"] \== "PROVEN" then do; if h[1] \== "odd" then left += 1; iterate; end
      if first, h[2] \== "" then o~append("##" h[2] || nl); first = .false
      select case h[1]
        when "concept" then o~append("##" t["title"] || nl || nl || t["text"] || nl)
        when "message" then do; o~append("### """t["title"]"""" || nl || nl || t["means"] t["do"] || nl); end
        when "fact" then do; s = t["steps"][1]; o~append("-" t["title"] || nl"  " || sentences~sentence(s) "The answer has: `"s["see"][1]"`" || nl); end
        otherwise do
          fresh = t["fresh"]; if fresh == .nil then fresh = ""
          if h[1] == "odd" then o~append("###" t["title"] || nl || nl"What we expected:" t["goal"] || nl || nl"What happens:" || nl); else o~append("##" t["title"] || nl || nl || t["goal"] || nl); if fresh~word(1) == "step", fresh~word(2)~datatype("W") then o~append("*On a system that is in use you may see something else at step" fresh~word(2)". This was written on a new one.*" || nl); if t["needs"]~items > 0 then o~append("Before you begin: do *"t["needs"][1]"*." || nl); l = self~leave(t); if l \== "" then o~append("If you are still in it from another task, leave first: do *"l"*, from step 2 on." || nl); n = 0; i = 0
          do s over t["steps"]
            i += 1; if s["verb"] == "happen" then do; o~append("**What has happened:**" sentences~sentence(s) s["note"] || nl); iterate; end
            if s["warn"] \== .nil then if s["warn"] \== "" then o~append("**Stop and think:**" s["warn"] || nl)
            n += 1; l = n"." sentences~sentence(s) s["note"]; o~append(l~strip("T")); do w over s["see"]; o~append(copies(" ", 3)"You see: """w""""); end
            p = pictures; if p \== "" then do; f = self~file(t["title"], i); if .File~new(p"/"f)~exists then o~append("" || nl || "   ![What you see now]("f")" || nl); end
          end
          if h[1] == "runbook" then o~append(nl"Last rehearsed:" t["proved"]"."); if h[1] == "odd" then o~append(nl"Still so on" t["proved"]"."); o~append("")
        end
      end
    end
  end
  o~append("---" || nl"Every step in this manual was done on" book~checked "before it was printed." || copies(" "left "part(s) could not be done again and were left out.", left > 0)); return o~toString("L", nl)
/* for the people who make the product: what surprised a writer who had the screen and not the code (D28) */
::method odd
  expose book sentences
  nl = "0a"x; o = .array~of("#" book~product": what surprised the writer", "", "The writer used the product without its code. Each entry was done, not guessed, and is done again at every check.", ""); n = 0
  do t over book~topics
    if t["kind"] \== "odd" then iterate; n += 1; o~append("##" n"." t["title"] || nl)
    select case t["state"]; when "PROVEN" then o~append("**Still so** on" t["proved"]"." || nl); when "GONE" then o~append("**No longer so** on" t["gone"]":" t["why"] || nl); otherwise o~append("Not checked yet." || nl); end
    o~append("Expected:" t["goal"] || nl); if t["needs"]~items > 0 then o~append("First do: *"t["needs"][1]"*." || nl); o~append("To do it again:" || nl); i = 0
    do s over t["steps"]; i += 1; o~append(i"." sentences~sentence(s)); do w over s["see"]; o~append(copies(" ", 3)"Seen: """w""""); end; end; o~append("")
  end
  if n = 0 then o~append("Nothing was written down as a surprise."); return o~toString("L", nl)
/* the same book for a reader that is a program: exact calls, what must be seen, and when to stop. Every value is in the book. */
::method howto
  expose book
  nl = "0a"x; o = .array~new; quote = .json~new
  o~append("---"nl"name: use-"book~product~lower~translate("-", " ")~changeStr("""", "")nl"description: How to use" book~product "from a program. Every call in it was done and seen on" book~checked".")
  names = ""; do t over book~topics; if t["state"] == "PROVEN", wordPos(t["kind"], "task runbook") > 0 then names = names";" t["title"]; end
  o~append("It can do:" names~substr(3)"."nl"---"nl)
  o~append("#" book~product": how to, for LLMs"nl)
  o~append("Each line in braces is one action: verb, the label on the control, the value. Values in it are examples; put your own in their place."nl"After an action marked SEE, look for those words. If they are not there, stop: do not go on to the next action, and do not try the same one again. Say what you saw."nl"What was seen came from an empty product with the example values: a count, or a name that you put in yourself, is another one for you."nl"When two controls have the same label, add near: words that stand just above the right one."nl)
  do t over book~topics
    if t["state"] \== "PROVEN" then iterate
    if t["kind"] == "concept" then o~append("##" t["title"] || nl || nl || t["text"] || nl)
    if wordPos(t["kind"], "task runbook") = 0 then iterate
    o~append("##" t["title"] || nl || nl || t["goal"] || nl); if t["needs"]~items > 0 then o~append("Needs first:" t["needs"][1]"."nl); lt = self~leave(t); if lt \== "" then o~append("If the first action is refused because the product is still open: do """lt""" without its first action, then begin again here."nl)
    do s over t["steps"]
      if s["verb"] == "happen" then do; o~append("- WHEN THIS HAS HAPPENED:" s["value"]); iterate; end
      if s["warn"] \== .nil then if s["warn"] \== "" then o~append("- STOP. Ask a person first:" s["warn"])
      l = ""; do k over .array~of("verb", "at", "label", "near", "value"); if s[k] \== .nil then if s[k] \== "" then l = l", """k""":" quote~toJSON(.JsonString~new(s[k])); end
      if s["verb"] == "type", s["value"] == "", s["secret"] == .nil then l = l", ""value"": """""
      if s["secret"] \== .nil then l = l", ""value"": ""(the password; ask the person, never write it down)"""
      o~append("- `{"l~substr(3)"}`"copies(" "s["note"], s["note"] \== "")); do w over s["see"]; o~append("  - SEE:" w); end
    end
    o~append("")
  end
  first = .true; do t over book~topics; if t["kind"] == "odd", t["state"] == "PROVEN" then do; if first then o~append("## Known problems, still so on" t["proved"] || nl); first = .false; x = ""; do s over t["steps"]; do w over s["see"]; x = w; end; end; o~append("-" t["title"]": expected:" t["goal"] "What is seen:" x); end; end; if \first then o~append("")
  first = .true
  do t over book~topics
    if t["state"] \== "PROVEN" then iterate
    if t["kind"] == "fact" then o~append("- To see that:" t["title"] "do `"t["steps"][1]["value"]"` at" t["steps"][1]["at"]". SEE:" t["steps"][1]["see"][1])
    if t["kind"] == "message" then do; if first then o~append("## What it says, and what that means"nl); first = .false; o~append("- """t["title"]""":" t["means"] t["do"]); end
  end
  return o~toString("L", nl)
::method leave private; expose book; use strict arg t; l = t["leave"]; if l == .nil | l == "" then return ""; b = book~topic(l); if b == .nil then return ""; if b["state"] \== "PROVEN" | l == t["title"] then return ""; return l
::method file class; use strict arg title, i; return title~lower~translate("-", " '")~changeStr("""", "")"-"i".png"
::method file; use strict arg title, i; return self~class~file(title, i)

/* the same as one page for a browser. Pictures are named beside it. */
::method html
  expose book
  m = self~markdown; o = .array~new; list = .false; nl = "0a"x; toc = ""; n = 0
  do l over m~makeArray(nl)
    t = l~strip
    select
      when l~abbrev("### ") then o~append(self~shut("list") || "<h3>"self~inline(l~substr(5))"</h3>")
      when l~abbrev("## ") then do; n += 1; toc = toc || "<a href=""#s"n""">"self~inline(l~substr(4))"</a>"; o~append("</ol><h2 id=""s"n""">"self~inline(l~substr(4))"</h2><ol>"); end
      when l~abbrev("# ") then o~append("<h1>"self~inline(l~substr(3))"</h1><nav></nav><ol>")
      when t~abbrev("![") then do; parse var t "](" f ")"; o~append("<img src="""f""" alt=""What you see now"">"); end
      when t~abbrev("You see: ") then o~append("<p class=""see"">You see" self~inline(t~substr(10))"</p>")
      when t~word(1)~right(1) == ".", t~word(1)~strip("T", ".")~datatype("W") then o~append("<li value="""t~word(1)~strip("T", ".")""">"self~inline(t~subword(2))"</li>")
      when t~abbrev("**What has happened:**") then o~append("<p class=""bad"">"self~inline(t)"</p>")
      when t~abbrev("**Stop and think:**") then o~append("<p class=""warn"">"self~inline(t)"</p>")
      when t~abbrev("- ") then o~append("<p class=""fact"">"self~inline(t~substr(3))"</p>")
      when t == "---" then o~append("</ol><hr>")
      when t == "" then nop
      otherwise o~append("<p>"self~inline(t)"</p>")
    end
  end
  b = o~toString("L", nl)~changeStr("<ol></ol>", "")~changeStr("<ol>" || nl || "</ol>", "")~changeStr("<nav></nav>", "<nav>"toc"</nav>")
  return "<!DOCTYPE html><html lang=""en""><meta charset=""utf-8""><meta name=""viewport"" content=""width=device-width""><title>"self~inline(book~title)"</title><style>"self~style"</style><main>" || b || "</main></html>"
::method shut private; use strict arg x; return ""
::method inline private
  use strict arg t
  t = t~changeStr("&", "&amp;")~changeStr("<", "&lt;")~changeStr(">", "&gt;")
  /* first what stands in code: a star in a command is a star */
  r = ""; do while t~countStr("`") >= 2; parse var t a "`" c "`" t; r = r || a"<code>"c~changeStr("*", "&#42;")"</code>"; end; t = r || t
  do c over .array~of(.array~of("**", "b"), .array~of("*", "i"))
    r = ""; do while t~countStr(c[1]) >= 2; i = t~pos(c[1]); j = t~pos(c[1], i + c[1]~length); if c[1] == "*", t~substr(max(1, i - 1), 1) \== " " then do; r = r || t~left(j - 1); t = t~substr(j); iterate; end
      r = r || t~left(i - 1)"<"c[2]">"t~substr(i + c[1]~length, j - i - c[1]~length)"</"c[2]">"; t = t~substr(j + c[1]~length); end; t = r || t
  end
  return t
::method style private
  return "body{margin:0;background:#fff;color:#1c2330;font:17px/1.55 system-ui,sans-serif}main{max-width:46rem;margin:0 auto;padding:2.5rem 1.2rem 5rem}h1{font-size:2rem;line-height:1.2}h2{margin:3rem 0 .5rem;font-size:1.45rem;border-top:3px solid #b3261e;padding-top:.8rem}h3{margin:1.6rem 0 .2rem;font-size:1.05rem}nav{display:flex;flex-direction:column;gap:.35rem;margin:1.5rem 0;padding:1rem 1.2rem;background:#f3f4f7}nav a{color:#1f4b8f}ol{padding-left:1.6rem}li{margin:.9rem 0 .2rem;padding-left:.3rem}code{background:#eef0f4;padding:.1rem .35rem;border-radius:3px;font-size:.92em;overflow-wrap:anywhere}.see{margin:.2rem 0 .2rem .3rem;color:#1d6b3a}.bad{background:#fdecea;border-left:4px solid #b3261e;padding:.7rem 1rem}.warn{background:#fff6dc;border-left:4px solid #b7791f;padding:.7rem 1rem;margin-top:1.4rem}.fact{margin:.8rem 0}img{display:block;max-width:100%;border:1px solid #ccd1da;margin:.6rem 0 1.2rem}hr{margin:3rem 0 1rem;border:0;border-top:1px solid #ccd1da}"
