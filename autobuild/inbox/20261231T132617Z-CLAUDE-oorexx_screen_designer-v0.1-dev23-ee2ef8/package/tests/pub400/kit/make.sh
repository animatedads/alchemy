# make.sh LIB NAME TYPE COMMAND - a compiler, with LIB as the current library; its listing goes into the folder listings
LONG=`printf '%-200s' "$4"`
system "CALL PGM($1/SDDO) PARM('$1' '$LONG')" > listings/$2.txt 2>&1
./there.sh $1 $2 "$3"
