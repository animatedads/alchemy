# cleanup.sh LIB - deletes what judge.sh made in LIB, each object by its name, and nothing else.
LIB=$1
if [ -z "$LIB" ]; then echo "usage: cleanup.sh LIBRARY"; exit 1; fi
for p in JCOMP JCOMPO JNUM JCTL JTWICE JCURLIB JRUN; do system "DLTPGM PGM($LIB/$p)" 2>&1; done
system "DLTF FILE($LIB/JLOG)" 2>&1
system "DLTF FILE($LIB/JSRC)" 2>&1
system "DLTDTAARA DTAARA($LIB/JOUT)" 2>&1
