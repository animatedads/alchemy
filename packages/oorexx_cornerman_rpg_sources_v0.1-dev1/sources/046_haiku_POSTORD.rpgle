     H DFTACTGRP(*NO)
     FORDERS    UF   E           K DISK
     FCUSTOMER  UF   E           K DISK
     FITEM      UF   E           K DISK
     C/FREE
       ORDNO = 0;
     C/END-FREE
     C     *IN90         DOWEQ     *OFF
     C     ORDNO         CHAIN     ORDERS            50
     C     OCUST         CHAIN     CUSTOMER          51
     C     OITEM         CHAIN     ITEM              52
     C/FREE
       if not *IN50 and STATUS = ' ';
         AMOUNT = 0;
         if *IN51;
           STATUS = 'C';
         elseif *IN52;
           STATUS = 'I';
         elseif QTY <= 0;
           STATUS = 'Q';
         elseif ONHAND < QTY;
           STATUS = 'S';
         else;
           if QTY >= 100;
             eval(h) AMOUNT = QTY * PRICE * 0.95;
           else;
             eval(h) AMOUNT = QTY * PRICE;
           endif;
           if BALANCE + AMOUNT > LIMIT;
             STATUS = 'L';
             AMOUNT = 0;
           else;
             STATUS = 'P';
             ONHAND = ONHAND - QTY;
             update ITEMR;
             BALANCE = BALANCE + AMOUNT;
             update CUSTR;
           endif;
         endif;
         update ORDERR;
       endif;
     C/END-FREE
     C     ORDNO         SETGT     ORDERS            90
     C/FREE
       if not *IN90;
         ORDNO = ORDNO + 1;
       endif;
     C/END-FREE
     C                   ENDDO
     C/FREE
       *INLR = *ON;
       return;
     C/END-FREE
