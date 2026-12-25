* strings.x68 - MC68000 with EASy68K tasks: the same program
START   LEA     TEXT,A0            left end
        LEA     TEXTEND,A1         one past the right end
SWAP    CMPA.L  A1,A0
        BCC     DONE
        MOVE.B  (A0),D0
        MOVE.B  -(A1),(A0)+
        MOVE.B  D0,(A1)
        BRA     SWAP
DONE    LEA     TEXT,A1            task 13: print up to the zero byte
        MOVEQ   #13,D0
        TRAP    #15
        MOVEQ   #9,D0              task 9: end
        TRAP    #15
TEXT    DC.B    'samxxeR yrreM'
TEXTEND DC.B    0
        END     START
