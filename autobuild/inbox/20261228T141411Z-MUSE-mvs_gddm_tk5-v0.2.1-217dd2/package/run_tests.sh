#!/bin/sh
# GDDM witness requires TK5/Hercules; static check only in Autobuild
test -f gddm/GDDM370.asm && grep -q GSARC gddm/GDDM370.asm && echo PASS
