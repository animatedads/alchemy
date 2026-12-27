**FREE
ctl-opt dftactgrp(*no) actgrp(*caller);

dcl-f ORDERS disk(*ext) usage(*update : *output) keyed;
dcl-f CUSTOMER disk(*ext) usage(*update : *output) keyed;
dcl-f ITEM disk(*ext) usage(*update : *output) keyed;

dcl-s wAmt packed(9:2);

read ORDERS;
dow not %eof(ORDERS);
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
          eval(h) wAmt = QTY * PRICE * 0.95;
        else;
          eval(h) wAmt = QTY * PRICE;
        endif;
        if BALANCE + wAmt > LIMIT;
          STATUS = 'L';
        else;
          STATUS = 'P';
          AMOUNT = wAmt;
          ONHAND = ONHAND - QTY;
          update ITEMR;
          BALANCE = BALANCE + wAmt;
          update CUSTR;
        endif;
      endif;
    endif;
    update ORDERR;
  endif;
  read ORDERS;
enddo;

*inlr = *on;
return;
