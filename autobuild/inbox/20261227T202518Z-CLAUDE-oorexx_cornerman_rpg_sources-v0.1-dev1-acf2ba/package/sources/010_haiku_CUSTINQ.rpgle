     FCUSTINQD  CF   E             WORKSTN
     FCUSTOMER  IF   E           K DISK
     C     *IN03         DOWEQ     *OFF
     C                   EXFMT     CUSTSCR
     C/FREE
       CNAME = ' ';
       CBAL = ' ';
       CCRED = ' ';
       MSG = ' ';
     C/END-FREE
     C     CUSTIN        CHAIN     CUSTOMER                           50
     C/FREE
       if *IN50;
         MSG = 'Customer not found';
       else;
         CNAME = NAME;
         CBAL = %char(BALANCE);
         CCRED = %char(LIMIT - BALANCE);
       endif;
       CUSTIN = 0;
     C/END-FREE
     C                   ENDDO
     C/FREE
       *INLR = *ON;
       return;
     C/END-FREE
