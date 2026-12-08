# Estate Jobs framework environment: the framework's own sources and the
# estate logging package only.  Everything the jobs use is loaded from the
# verified namespace that `rexx bin/estate.rex check` builds.
# Sourced as ". ./env.sh" from the package root. bash names this file in
# BASH_SOURCE; a plain sh has only $0, which is the shell itself, so then the
# current folder is the package root.
case "${BASH_SOURCE:-$0}" in
  */env.sh|env.sh) here=$(dirname "${BASH_SOURCE:-$0}") ;;
  *) here=. ;;
esac
ESTATE_ROOT=$(cd "$here" && pwd)
: "${ESTATE_REPO:=$HOME/alchemy-autobuild/repo}"
export ESTATE_REPO
REXX_PATH="$ESTATE_ROOT/src:$ESTATE_REPO/packages/oorexx_logging_v0.7/src"
export REXX_PATH
