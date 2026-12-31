/* winnames.rex DIRECTORY: Windows file names for the programs of a directory tree (winnames.cls).
   Architecture: Tom Dyer.  Coding: Claude (Fable 5.2).  CPL v1.0.
   Without an argument: the current directory. */
parse arg treeRoot
if treeRoot == '' then treeRoot = directory()
namer = .WindowsNames~new(treeRoot)
say 'winnames:' namer~apply 'name(s) added under' treeRoot
return 0
::requires 'winnames.cls'
