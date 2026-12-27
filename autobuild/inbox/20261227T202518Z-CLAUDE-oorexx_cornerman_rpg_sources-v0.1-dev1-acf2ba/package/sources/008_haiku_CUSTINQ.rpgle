     FCUSTINQD  CF   E             WORKSTN
     FCUSTOMER  IF   E           K DISK
     C/FREE
       dow not *IN03;
         exfmt CUSTSCR;
         if *IN03;
           leave;
         endif;
         CNAME = ' ';
         CBAL = ' ';
         CCRED = ' ';
         MSG = ' ';
         chain CUSTIN CUSTOMER;
         if %found(CUSTOMER);
           CNAME = NAME;
           CBAL = %char(BALANCE);
           CCRED = %char(LIMIT - BALANCE);
         else;
           MSG = 'Customer not found';
         endif;
         CUSTIN = 0;
       enddo;
       *INLR = *ON;
       return;
     C/END-FREE
