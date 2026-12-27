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
         if CUSTIN = ' ' or %check('0123456789': %trim(CUSTIN)) > 0;
           MSG = 'Customer not found';
         else;
           CUSTNO = %dec(%trim(CUSTIN):5:0);
           chain CUSTNO CUSTOMER;
           if %found(CUSTOMER);
             CNAME = NAME;
             CBAL = %char(BALANCE);
             CCRED = %char(LIMIT - BALANCE);
           else;
             MSG = 'Customer not found';
           endif;
         endif;
         CUSTIN = ' ';
       enddo;
       *INLR = *ON;
       return;
     C/END-FREE
