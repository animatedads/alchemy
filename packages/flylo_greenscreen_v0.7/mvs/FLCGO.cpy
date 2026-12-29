      * FLCGO.cpy - CARGO VSAM KSDS record, 64 bytes.
      * Key CG-KEY (AWB) offset 0 length 10. Weights grams.
      * CG-VOLG = ceil(L*W*H cm * 1000 / 6000);
      * CG-CHGG = max(CG-GROSSG, CG-VOLG).
       01  CG-REC.
           05  CG-KEY                PIC X(10).
           05  CG-COMPANY            PIC X(8).
           05  CG-FROM               PIC X(3).
           05  CG-TO                 PIC X(3).
           05  CG-GROSSG             PIC 9(9).
           05  CG-VOLG               PIC 9(9).
           05  CG-CHGG               PIC 9(9).
           05  CG-STATUS             PIC X(10).
           05  FILLER                PIC X(3).
