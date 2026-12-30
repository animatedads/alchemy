# cleanup.sh LIB - deletes what judge.sh made in LIB, each object by its name, and what the jobs SDWAG5 and SDWAG6 printed.  Nothing else.
LIB=$1
if [ -z "$LIB" ]; then echo "usage: cleanup.sh LIBRARY"; exit 1; fi
for p in SDDO SDSH SDA SDP SDMNT SDWRKCU SDTX4 SDWAG4 SDTX5 SDWAG5 SDTX6 SDWAG6; do system "DLTPGM PGM($LIB/$p)" 2>&1; done
for f in SDQSCR SDCUSTM SDSAL SDWRKS SDLOG5 SDLOG6 SDSRC; do system "DLTF FILE($LIB/$f)" 2>&1; done
for d in 5 6; do
  for s in QSYSPRT SDTX$d SDWAG$d QPJOBLOG; do
    system "DLTSPLF FILE($s) JOB(SDWAG$d) SPLNBR(*LAST)" > /dev/null 2>&1
    system "DLTSPLF FILE($s) JOB(SDWAG$d) SPLNBR(*LAST)" > /dev/null 2>&1
  done
done
echo "cleanup: end"
