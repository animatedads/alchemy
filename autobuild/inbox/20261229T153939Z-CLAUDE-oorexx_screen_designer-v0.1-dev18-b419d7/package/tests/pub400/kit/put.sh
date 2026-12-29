# put.sh LIB FILE MEMBER - a file of this folder becomes a member of SDSRC
system "CPYFRMSTMF FROMSTMF('`pwd`/$2') TOMBR('/QSYS.LIB/$1.LIB/SDSRC.FILE/$3.MBR') MBROPT(*REPLACE) STMFCCSID(1208)" > put.tmp 2>&1
if [ $? -ne 0 ]; then cat put.tmp; fi
