# env.sh - sets REXX_PATH for Steel Cage: source it with CAGE_HOME set.  Architecture: Tom Dyer.  Claude (Opus 5.6)
# The packages and their versions are in needs.txt, one source folder on each line, below $ALCHEMY_REPO_ROOT/packages.
# CAGE_FIRST = folders of your own (a:b), searched before all others: that is how your machines get in.
: "${ALCHEMY_REPO_ROOT:=$(cd "$CAGE_HOME/../.." && pwd)}"; P=$ALCHEMY_REPO_ROOT/packages; R=$CAGE_HOME/src
while read -r d; do [ -d "$P/$d" ] || { echo "steel cage: missing $P/$d" >&2; exit 1; }; R=$R:$P/$d; done < "$CAGE_HOME/bin/needs.txt"
export ALCHEMY_REPO_ROOT ESTATE_PACKAGES="$P" REXX_PATH="${CAGE_FIRST:+$CAGE_FIRST:}$R" SLAM_PKGDB="$P/oorexx_slam_pkgdb_v0.4"
# dev10 (WE9): the web console of an AS/400 makes its secrets with libcrypto, through the Foreign Runtime
case ":$LD_LIBRARY_PATH:" in *":$P/oorexx_foreign_runtime_v0.22.6/build:"*) ;; *) LD_LIBRARY_PATH=$P/oorexx_foreign_runtime_v0.22.6/build${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}; export LD_LIBRARY_PATH;; esac
