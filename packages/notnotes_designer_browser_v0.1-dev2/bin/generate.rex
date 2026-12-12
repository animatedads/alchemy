/* Build a plain upstream ooDialog .rex with the accepted OodDesign generator. */
parse arg output
if output=="" then output="NotNotesBrowser.rex"
source=.NotNotesBrowserDesign~build~generate
stream=.Stream~new(output)
ignore=stream~open("write replace")
ignore=stream~charOut(source)
ignore=stream~close
say "NOTNOTES_DESIGNER_GENERATED" output
return 0
::requires "NotNotesBrowserDesign.cls"
