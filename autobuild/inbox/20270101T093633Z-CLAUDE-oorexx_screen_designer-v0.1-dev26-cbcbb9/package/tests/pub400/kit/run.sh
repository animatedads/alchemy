# run.sh LIB - runs judge.sh and puts what it says into the folder answers, without the names of the user and of the library.
# The name of the user is taken from whoami and also from the names of our two jobs.
# Architecture: Tom Dyer.  Code: Claude (Opus 5.6), 29 December 2026.
LIB=$1
if [ -z "$LIB" ]; then echo "usage: run.sh LIBRARY"; exit 1; fi
cd `dirname $0`
mkdir -p answers
LOW=`whoami`
if [ -z "$LOW" ]; then echo "whoami gives no name: the answers could not be cleaned, nothing was run"; exit 1; fi
UP=`echo $LOW | tr a-z A-Z`
./judge.sh $LIB > raw.txt 2>&1
JOB=`grep '/SDWAG[56]' raw.txt | head -1 | sed 's:/SDWAG[56].*::; s:.*/::'`
if [ -z "$JOB" ]; then JOB=$UP; fi
JLOW=`echo $JOB | tr A-Z a-z`
for f in raw.txt listings/*.txt; do
  sed "s/$LIB/SDLIB/g; s/$UP/SDUSER/g; s/$LOW/sduser/g; s/$JOB/SDUSER/g; s/$JLOW/sduser/g" $f > answers/`basename $f`
done
rm raw.txt
tail -1 answers/raw.txt
