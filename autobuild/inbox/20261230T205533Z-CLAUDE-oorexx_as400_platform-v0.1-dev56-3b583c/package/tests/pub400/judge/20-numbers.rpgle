     H DFTACTGRP(*NO) ACTGRP(*NEW)
     FJLOG      O  A F  80         DISK
     DP5               S              5P 2
     DP7               S              7P 0
     DI5               S              5I 0
     DC                S             40A   VARYING
     DLINE             S             80A
      /FREE
       p5 = 10 / 3;
       c = 'J20A ' + %char(p5);
       exsr put;
       eval(h) p5 = 2 / 3;
       c = 'J20B ' + %char(p5);
       exsr put;
       p7 = %int(-7.9);
       c = 'J20C ' + %char(p7);
       exsr put;
       p7 = %inth(-7.5);
       c = 'J20D ' + %char(p7);
       exsr put;
       c = 'J20E ' + %editc(p7:'J');
       exsr put;
       c = 'J20F ' + %char(%rem(-7:3)) + ' ' + %char(%div(-7:3));
       exsr put;
       monitor;
         i5 = 30000;
         i5 = i5 + 30000;
         c = 'J20G ' + %char(i5);
       on-error;
         c = 'J20G status ' + %char(%status);
       endmon;
       exsr put;
       monitor;
         p7 = %int('12X');
         c = 'J20H ' + %char(p7);
       on-error;
         c = 'J20H status ' + %char(%status);
       endmon;
       exsr put;
       monitor;
         c = 'abc';
         c = %subst(c:4);
         c = 'J20I [' + c + ']';
       on-error;
         c = 'J20I status ' + %char(%status);
       endmon;
       exsr put;
       c = 'J20J ' + %char(%scan('B':'ABCB':3));
       c = c + ' ' + %replace('XY':'cabbage':2:2);
       c = c + ' [' + %trim('  x ') + ']';
       exsr put;
       *inlr = *on;
       return;
      /END-FREE
     C     PUT           BEGSR
     C                   EVAL      LINE = C
     C                   EXCEPT    PUTL
     C                   ENDSR
     OJLOG      EADD         PUTL
     O                       LINE                80
