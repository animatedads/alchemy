# judge.sh LIB - runs on the IBM i, in the folder where it stands.  It makes objects whose names begin with SD in the library LIB, and nothing else.
# No program with DSPLY is called: in a job without a screen that writes to the operator of the machine.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
LIB=$1
if [ -z "$LIB" ]; then echo "usage: judge.sh LIBRARY"; exit 1; fi
cd `dirname $0`
mkdir -p listings
echo "=== 00 the machine"
uname -s
system "DSPSYSVAL SYSVAL(QCCSID)" 2>&1 | grep QCCSID
for c in CRTDSPF CRTRPGPGM CRTBNDRPG CRTCBLPGM CRTBNDCBL SBMDBJOB; do
  if system "CHKOBJ OBJ(QSYS/$c) OBJTYPE(*CMD)" > /dev/null 2>&1; then echo "SD00 $c yes"; else echo "SD00 $c no"; fi
done
echo "=== 01 the source file and a starter"
system "CRTSRCPF FILE($LIB/SDSRC) RCDLEN(112)" 2>&1
./put.sh $LIB SDDO.clle SDDO
system "CRTBNDCL PGM($LIB/SDDO) SRCFILE($LIB/SDSRC) SRCMBR(SDDO)" > listings/SDDO.txt 2>&1
./there.sh $LIB SDDO "*PGM"
echo "=== 10 display files"
for n in SDQSCR SDCUSTM SDSAL SDWRKS; do
  ./put.sh $LIB $n.dspf $n
  ./make.sh $LIB $n "*FILE" "CRTDSPF FILE($LIB/$n) SRCFILE($LIB/SDSRC)"
  system "DSPFFD FILE($LIB/$n)" > listings/$n.fields.txt 2>&1
done
echo "=== 20 RPG III"
for n in SDSH SDA; do
  ./put.sh $LIB $n.rpg $n
  ./make.sh $LIB $n "*PGM" "CRTRPGPGM PGM($LIB/$n) SRCFILE($LIB/SDSRC)"
done
echo "=== 30 RPG IV"
for n in SDP SDMNT SDWRKCU; do
  ./put.sh $LIB $n.rpgle $n
  ./make.sh $LIB $n "*PGM" "CRTBNDRPG PGM($LIB/$n) SRCFILE($LIB/SDSRC)"
done
echo "=== 40 COBOL"
for n in SDTX4 SDWAG4; do
  ./put.sh $LIB $n.cbl $n
  ./make.sh $LIB $n "*PGM" "CRTCBLPGM PGM($LIB/$n) SRCFILE($LIB/SDSRC)"
done
echo "=== 50 two decks as Punch writes them"
for d in 5 6; do
  sed "s/SDLIB/$LIB/g" SDDECK$d.txt > deck.tmp
  ./put.sh $LIB deck.tmp SDDECK$d
  system "SBMDBJOB FILE($LIB/SDSRC) MBR(SDDECK$d)" 2>&1
done
sleep 60
for d in 5 6; do
  ./there.sh $LIB SDTX$d "*PGM"
  ./there.sh $LIB SDWAG$d "*PGM"
  echo "--- the log of deck $d"
  system "CPYF FROMFILE($LIB/SDLOG$d) TOFILE(*PRINT)" > listings/SDLOG$d.txt 2>&1
  grep "SMITH\|JONES\|BROWN\|TOTAL\|SDTX$d\|SDWAG$d\|CPF" listings/SDLOG$d.txt | cut -c1-200
done
echo "=== 99 end"
