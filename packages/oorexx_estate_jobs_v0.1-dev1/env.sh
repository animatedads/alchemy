# Estate Jobs framework environment: the framework's own sources and the
# estate logging package only.  Everything the jobs use is loaded from the
# verified namespace that `rexx bin/estate.rex check` builds.
ESTATE_ROOT=$(cd "$(dirname "${BASH_SOURCE:-$0}")" && pwd)
: "${ESTATE_REPO:=$HOME/alchemy-autobuild/repo}"
export ESTATE_REPO
REXX_PATH="$ESTATE_ROOT/src:$ESTATE_REPO/packages/oorexx_logging_v0.7/src"
export REXX_PATH
