#!/bin/sh
# Checks the briefing carries its contracts, decisions and credits.  Claude (Opus 5.5).
set -eu
cd "$(dirname "$0")/.."
n=0
for t in "Architecture:** Tom Dyer" "Written by:** Claude (Opus 5.5)" "C1. One state root" "C2. Secrets outside the state root" "C3. A consistent snapshot command" "C4. A verified restore" "C5. Role and epoch, with a fence" "C6. Health" "C7. Graceful drain" "C8. MCP survives a failover" "C9. Logging" "C10. Forward-only migrations" "C11. The restore drill is a command" "C12. One package" "cornerman_flip.rex" "A DNS edge makes recovery need approval" "Decisions for Tom" "NOT in the field yet"; do
  grep -qF "$t" BRIEF.md || { echo "FAIL BRIEF.md lacks: $t"; exit 1; }
  n=$((n+1))
done
cmp -s BRIEF.md README.md || { echo "FAIL README.md differs from BRIEF.md"; exit 1; }
echo "PASS cornerman_infrastructure_brief v0.1 ($n checks)"
