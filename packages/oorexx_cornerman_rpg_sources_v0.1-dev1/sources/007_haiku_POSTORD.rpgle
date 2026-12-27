     H DFTACTGRP(*NO)
     FORDERS    UF   E           K DISK
     FCUSTOMER  UF   E           K DISK
     FITEM      UF   E           K DISK
     C                   READ      ORDERS                             90
     C     *IN90         DOWEQ     *OFF
     C/FREE
       if STATUS = ' ';
         AMOUNT = 0;
         chain OCUST CUSTOMER;
         if not %found(CUSTOMER);
           STATUS = 'C';
         else;
           chain OITEM ITEM;
           if not %found(ITEM);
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
         endif;
         update ORDERR;
       endif;
     C/END-FREE
     C                   READ      ORDERS                             90
     C                   ENDDO
     C/FREE
       *INLR = *ON;
       return;
     C/END-FREE
