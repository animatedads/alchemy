/* Rexxmas Browser runner.
   rexx browser.rex page.html [--width 80] [--ansi] [--dump-dom]
                             [--computed selector] [--click selector]
   HTTP and HTTPS URLs work (estate ApiClient TLS; see BROWSER-MERGE.md). */
parse arg args
width = 0
ansi = -1
prompt = 1
dump = 0
computed = ""
click = ""
follow = ""
file = ""
words = args~makeArray(" ")
i = 1
do while i <= words~items
  w = words[i]
  select
    when w = "--width" then do
      i = i + 1
      width = words[i]
    end
    when w = "--ansi" | w = "--colour" | w = "--color" then ansi = 1
    when w = "--no-colour" | w = "--no-color" | w = "--plain" then ansi = 0
    when w = "--no-prompt" then prompt = 0
    when w = "--dump-dom" then dump = 1
    when w = "--computed" then do
      i = i + 1
      computed = words[i]
    end
    when w = "--click" then do
      i = i + 1
      click = words[i]
    end
    when w = "--follow" then do
      i = i + 1
      follow = words[i]
    end
    otherwise file = w
  end
  i = i + 1
end
/* startup: ask size + colours when interactive and not specified */
address system "test -t 0" with output stem ttyout.
interactive = (rc = 0)
if ansi < 0 then ansi = interactive
if width = 0 then do
  width = 80
  if prompt, interactive then do
    say "Rexxmas Browser - terminal size?"
    say "  1) 60 columns   2) 80 columns (default)   3) 100 columns   4) 120 columns"
    say "  or type a width, Enter for 80:"
    parse pull choice
    select
      when choice = "1" then width = 60
      when choice = "3" then width = 100
      when choice = "4" then width = 120
      when datatype(choice, "W"), choice >= 20, choice <= 300 then width = choice
      otherwise width = 80
    end
    say "Colours? (Y/n)"
    parse pull colourChoice
    if lower(left(colourChoice, 1)) = "n" then ansi = 0
    else ansi = 1
  end
end
browser = .RexxmasBrowser~new(width, .WebTransport~new)
if file == "" | file = "-" then do
  html = ""
  do while lines() > 0
    html = html || linein() || "0a"x
  end
  browser~loadHTML(html)
end
else if left(file, 7) = "http://" | left(file, 8) = "https://" then browser~loadURL(file)
else browser~loadFile(file)
if click \== "" then browser~clickSelector(click)
if follow \== "" then browser~followLinkText(follow)
if dump then say browser~dumpDOM
else if computed \== "" then do
  style = browser~computedStyleFor(computed)
  if style~identityHash == .nil~identityHash then say "no element matches" computed
  else do k over style~allIndexes~sort
    say k || ": " || style[k]
  end
end
else do
  if browser~title \== "" then say "== " || browser~title || " =="
  say browser~render(ansi)
end
do alert over browser~alertsList
  say "[alert]" alert
end
browser~close
::requires "Browser.cls"
::requires "WebTransport.cls"
