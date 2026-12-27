     H DFTACTGRP(*NO)
     FORDERS    UF   E           K DISK
     FCUSTOMER  UF   E           K DISK
     FITEM      UF   E           K DISK
     C                   READ      ORDERS                             90
     C     *IN90         DOWEQ     *OFF
     C     OCUST         CHAIN     CUSTOMER                           50
     C     OITEM         CHAIN     ITEM                               51
     C/FREE
       if STATUS = ' ';
         AMOUNT = 0;
         if *IN50;
           STATUS = 'C';
         elseif *IN51;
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
     C                   READ      ORDERS                             90
     C                   ENDDO
     C/FREE
       *INLR = *ON;
       return;
     C/END-FREE
