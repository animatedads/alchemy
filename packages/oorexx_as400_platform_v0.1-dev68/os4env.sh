# os4env.sh - sets what the platform needs, for a first try.  Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
# Use it from this folder, in a shell (sh, bash, zsh), with a dot and a blank before it:
#     . ./os4env.sh
# It needs the whole repository around this folder (packages/...), and ooRexx (rexx) on PATH.
if [ ! -f tools/paths.rex ]; then echo "os4env.sh: go into the folder of the package first (the one with as400.rex)"; return 1 2>/dev/null || exit 1; fi
eval "$(rexx tools/paths.rex)"
rexx tools/paths.rex check | grep -v "^ok" 
