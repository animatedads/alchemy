# there.sh LIB OBJECT TYPE - says whether it was made
if system "CHKOBJ OBJ($1/$2) OBJTYPE($3)" > /dev/null 2>&1; then echo "SD $2 made"; else echo "SD $2 NOT made"; fi
