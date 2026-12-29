# judge.sh LIB - runs on the IBM i, in the folder where it stands.  It makes objects whose names begin with J in the library LIB, and nothing else.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
LIB=$1
if [ -z "$LIB" ]; then echo "usage: judge.sh LIBRARY"; exit 1; fi
cd `dirname $0`
HERE=`pwd`
mkdir -p listings
echo "=== 00 the machine"
uname -s
system "DSPSYSVAL SYSVAL(QCCSID)" 2>&1 | grep QCCSID
for c in CRTBNDCBL CRTCBLPGM CRTBNDRPG CRTRPGPGM CRTBNDCL CRTCLPGM CRTPLIPGM CRTBNDC SBMDBJOB CPYFRMSTMF; do
  if system "CHKOBJ OBJ(QSYS/$c) OBJTYPE(*CMD)" > /dev/null 2>&1; then echo "J00 $c yes"; else echo "J00 $c no"; fi
done
echo "=== 01 the source file"
system "CRTSRCPF FILE($LIB/JSRC) RCDLEN(112)" 2>&1
echo "=== 02 the file for the answers, and a small starter"
system "CPYFRMSTMF FROMSTMF('$HERE/05-jlog.pf') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JLOG.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "DLTF FILE($LIB/JLOG)" > /dev/null 2>&1
system "CRTPF FILE($LIB/JLOG) SRCFILE($LIB/JSRC) SRCMBR(JLOG)" > listings/JLOG.txt 2>&1
tail -3 listings/JLOG.txt
system "CPYFRMSTMF FROMSTMF('$HERE/06-run.clle') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JRUN.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "CRTBNDCL PGM($LIB/JRUN) SRCFILE($LIB/JSRC) SRCMBR(JRUN)" > listings/JRUN.txt 2>&1
tail -3 listings/JRUN.txt
echo "=== 10 COBOL: COMPUTE, ILE compiler"
system "CPYFRMSTMF FROMSTMF('$HERE/10-compute.cbl') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JCOMP.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "CRTBNDCBL PGM($LIB/JCOMP) SRCFILE($LIB/JSRC) SRCMBR(JCOMP)" > listings/JCOMP.txt 2>&1
tail -3 listings/JCOMP.txt
system "CALL PGM($LIB/JRUN) PARM('$LIB' 'JCOMP')" 2>&1
echo "=== 11 COBOL: COMPUTE, the old compiler"
system "CRTCBLPGM PGM($LIB/JCOMPO) SRCFILE($LIB/JSRC) SRCMBR(JCOMP)" > listings/JCOMPO.txt 2>&1
tail -3 listings/JCOMPO.txt
system "CALL PGM($LIB/JRUN) PARM('$LIB' 'JCOMPO')" 2>&1
echo "=== 20 RPG: numbers and errors"
system "CPYFRMSTMF FROMSTMF('$HERE/20-numbers.rpgle') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JNUM.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "CRTBNDRPG PGM($LIB/JNUM) SRCFILE($LIB/JSRC) SRCMBR(JNUM)" > listings/JNUM.txt 2>&1
tail -3 listings/JNUM.txt
system "CALL PGM($LIB/JRUN) PARM('$LIB' 'JNUM')" 2>&1
echo "=== 30 CL: values"
system "CPYFRMSTMF FROMSTMF('$HERE/30-control.clle') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JCTL.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "CRTBNDCL PGM($LIB/JCTL) SRCFILE($LIB/JSRC) SRCMBR(JCTL)" > listings/JCTL.txt 2>&1
tail -3 listings/JCTL.txt
system "CALL PGM($LIB/JCTL)" 2>&1
echo "=== 40 a deck of cards"
system "CPYFRMSTMF FROMSTMF('$HERE/40-twice.rpgle') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JTWICE.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "CRTBNDRPG PGM($LIB/JTWICE) SRCFILE($LIB/JSRC) SRCMBR(JTWICE)" > listings/JTWICE.txt 2>&1
tail -3 listings/JTWICE.txt
system "CPYFRMSTMF FROMSTMF('$HERE/41-curlib.clle') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JCURLIB.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "CRTBNDCL PGM($LIB/JCURLIB) SRCFILE($LIB/JSRC) SRCMBR(JCURLIB)" > listings/JCURLIB.txt 2>&1
tail -3 listings/JCURLIB.txt
sed "s/&LIB/$LIB/g" 42-deck.txt > deck.tmp
system "CPYFRMSTMF FROMSTMF('$HERE/deck.tmp') TOMBR('/QSYS.LIB/$LIB.LIB/JSRC.FILE/JDECK.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" 2>&1
system "DLTDTAARA DTAARA($LIB/JOUT)" > /dev/null 2>&1
system "CRTDTAARA DTAARA($LIB/JOUT) TYPE(*CHAR) LEN(50)" 2>&1
system "SBMDBJOB FILE($LIB/JSRC) MBR(JDECK)" 2>&1
sleep 30
system "DSPDTAARA DTAARA($LIB/JOUT)" 2>&1
echo "=== 50 the answers of the programs"
system "CPYF FROMFILE($LIB/JLOG) TOFILE(*PRINT)" 2>&1
echo "=== 90 messages"
echo "J90A"
system "DLTPGM PGM($LIB/JNOTHERE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90B"
system "DSPOBJD OBJ($LIB/JNOTHERE) OBJTYPE(*PGM)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90C"
system "CHKOBJ OBJ($LIB/JNOTHERE) OBJTYPE(*FILE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90D"
system "CHKOBJ OBJ($LIB/JSRC) OBJTYPE(*FILE) MBR(NOMEMBER)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90E"
system "CRTSRCPF FILE($LIB/JSRC)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90F"
system "RMVM FILE($LIB/JSRC) MBR(NOMEMBER)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90G"
system "CALL PGM($LIB/JNOTHERE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90H"
system "DSPLIB LIB(JNOTHERE99)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90I"
system "ADDLIBLE LIB(JNOTHERE99)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90J"
system "DSPDTAARA DTAARA($LIB/JNOTHERE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90K"
system "CLRPFM FILE($LIB/JNOTHERE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90L"
system "DLTF FILE($LIB/JNOTHERE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90M"
system "CPYF FROMFILE($LIB/JNOTHERE) TOFILE($LIB/JSRC) MBROPT(*ADD)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90N"
system "JNOSUCHCMD" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90O"
system "CRTDTAARA DTAARA($LIB/JAREA) TYPE(*WRONG)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90P"
system "DSPOBJD NOSUCHKEY(1)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90Q"
system "CRTDTAARA TYPE(*CHAR)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90R"
system "SBMDBJOB FILE($LIB/JNOTHERE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90S"
system "SBMDBJOB FILE($LIB/JSRC) MBR(NOMEMBER)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90T"
system "RNMOBJ OBJ($LIB/JNOTHERE) OBJTYPE(*PGM) NEWOBJ(JX)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90U"
system "DLTOVR FILE(JNOTHERE)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "J90V"
system "DSPJOB JOB(999999/NOUSER/NOJOB)" 2>&1 | grep "^ *[A-Z][A-Z][A-Z0-9][0-9A-F][0-9A-F][0-9A-F][0-9A-F]"
echo "=== 99 end"
