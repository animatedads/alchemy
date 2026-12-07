#!/bin/sh
# Checks that SPEC.md carries the terms the stream and Cornerman rely on.
f="$(dirname "$0")/../SPEC.md"
fail=0
for t in "Architecture: Tom Dyer" "PROTECTED" "AlchemySecurityManager" "oorexx_access_permissions_v0.2" "RoleAuthority" "ScopeCeiling" "SessionDispatcher" "ActionMap" "WireUISecuredApplication" "CORNERMAN.MCP" "CmUserChannelSurface" "R4" "unsecured-caller" "RB01" "RB18" "98.948" "static \`::requires\`" "wouldAllow"; do
  if grep -qF -- "$t" "$f"; then echo "PASS term: $t"; else echo "FAIL term: $t"; fail=1; fi
done
if [ $fail -eq 0 ]; then echo "ALL PASS"; else echo "SOME FAIL"; exit 1; fi
