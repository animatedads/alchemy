# env.sh - paths for the WordNet store. Source it: . wordnet/env.sh
# ALCHEMY_REPO_ROOT points at a checkout of animatedads/alchemy.
# Architecture: Tom Dyer. Code: Claude (Opus 5.5).
HERE=$(CDPATH= cd -- "$(dirname -- "${BASH_SOURCE:-$0}")" && pwd)
: "${ALCHEMY_REPO_ROOT:?set ALCHEMY_REPO_ROOT to your animatedads/alchemy checkout}"
P="$ALCHEMY_REPO_ROOT/packages"
# v0.43: reading.cls writes said-back sentences as Structured Utterances
# v0.48: crypto v0.8.5 with its Foreign Runtime provider (OpenSSL SHA-256)
SU="$P/structured_utterance_v0.3/src:$P/alchemy_objects_v0.8/src:$P/oorexx_crypto_v0.8.6/src:$P/runtime_reference_v0.4/src:$P/oorexx_foreign_runtime_v0.22.6/rexx:$P/oorexx_logging_v0.7/src"
export REXX_PATH="$HERE:$P/oorexx_native_database_backends_v0.1/src:$P/oorexx_rexxsql_backend_v0.1/src:$P/oorexx_reasoned_thought_v0.1/src:$SU${REXX_PATH:+:$REXX_PATH}"
export LD_LIBRARY_PATH="$HERE/lib:$P/oorexx_foreign_runtime_v0.22.6/build:$P/oorexx_crypto_v0.8.6/native${LD_LIBRARY_PATH:+:$LD_LIBRARY_PATH}"
