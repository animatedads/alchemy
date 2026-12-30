/* RsTargets.cls - a target from the operator's file. The writer never sees or changes this file.
     target web|cage|class    name WORDS FOR THE READER
     home ADDRESS             undo COMMAND            rule LINE        (web: rules of the browser session)
     model FILE               call NAME=words for the reader           (cage)
     secret LABEL=FILE        what goes into a field that hides its text; the writer gives no value and never sees it
     class FILE NAME          a target class from elsewhere: NAME~new(directory of this file), with the folder in "FOLDER"
     speech FILE NAME         its speech class: NAME~new(directory of this file); without it the words of a web page are used
     with KEY=VALUE           words for that class, in the directory "WITH"
     verbs SENTENCE           what a model is told about the verbs of that class
     brief SENTENCE           what the operator tells the writer before he starts
     title, reader            of the book
   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
::class RsTargets public
::method read class
  use strict arg file
  d = .directory~new; d["rule"] = .array~new; d["call"] = .directory~new; d["brief"] = .array~new; d["with"] = .directory~new; d["secret"] = .directory~new; s = .stream~new(file); s~open("read")
  do l over s~charIn(1, s~chars)~makeArray("0a"x)
    parse var l l "#"; l = l~strip; if l == "" then iterate; parse var l k v; k = k~lower; v = v~strip
    select
      when k == "rule" then d["rule"]~append(v)
      when k == "with" then do; parse var v n "=" f; d["with"][n~strip] = f~strip; end
      when k == "brief" then d["brief"]~append(v)
      when k == "secret" then do; parse var v n "=" f; f = f~strip; x = .stream~new(f); if x~open("read") \== "READY:" then raise syntax 93.900 array("the file of the secret" n~strip "cannot be read"); d["secret"][n~strip] = x~lineIn; x~close; end
      when k == "call" then do; parse var v n "=" w; d["call"][n~strip~upper] = w~strip; end
      when wordPos(k, "target name home undo model title reader class speech verbs") > 0 then d[k] = v
      otherwise raise syntax 93.900 array("the target file has a word that is not known:" k)
    end
  end
  s~close; return d
/* the classes are loaded only when they are needed: a web target needs no cage */
::method make class
  use strict arg d, folder
  if d["target"] == "web" then do; p = .Package~new(self~where"/RsWebTarget.cls"); u = d["undo"]; if u == .nil then u = ""; return p~findClass("RsWebTarget")~new(d["name"], d["home"], d["rule"]~toString("L", "0a"x), u); end
  if d["target"] == "cage" then do; p = .Package~new(self~where"/RsCageTarget.cls"); return p~findClass("RsCageTarget")~new(d["name"], d["model"], folder, d["call"]); end
  if d["target"] == "class" then do; d["folder"] = folder; return self~from(d["class"])~new(d); end
  raise syntax 93.900 array("target is web, cage or class")
/* a class by its file and its name; a file without a folder is searched as ::requires does */
::method from class private
  use strict arg v
  if v == .nil then raise syntax 93.900 array("the target file has no line: class FILE NAME"); f = v~word(1); c = .Package~new(f)~findClass(v~word(2))
  if c == .nil then raise syntax 93.900 array("there is no class" v~word(2) "in" f); return c
/* the words of a step, for the printers */
::method speech class
  use strict arg d
  if d["target"] == "cage" then return .RsCageSpeech~new(d["name"], d["call"]); if d["target"] == "class", d["speech"] \== .nil then return self~from(d["speech"])~new(d)
  return .RsWebSpeech~new(d["name"])
::method where class private; return filespec("location", .context~package~name)~strip("T", "/")

::requires "RsSpeech.cls"
