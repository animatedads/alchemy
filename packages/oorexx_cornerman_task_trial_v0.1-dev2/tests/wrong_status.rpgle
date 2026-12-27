/* CRTBNDRPG: ORDERPRC */
**FREE
ctl-opt dftactgrp(*no);

dcl-pi *n;
  qty    packed(5:0) const;
  price  packed(7:2) const;
  class  char(1) const;
  total  packed(11:2);
  status char(1);
end-pi;

dcl-s gross packed(15:2);
dcl-s net   packed(15:2);
dcl-s rate  packed(5:4) inz(0);

if qty <= 0 or price < 0;
  total = 0;
  status = 'E';
endif;

if qty > 0 and price >= 0;
  gross = qty * price;
  select;
    when class = 'A' and gross >= 1000;
      rate = 0.10;
    when class = 'A';
      rate = 0.05;
    when class = 'B' and gross >= 1000;
      rate = 0.05;
    other;
      rate = 0;
  endsl;
  eval(h) net = gross * (1 - rate);
  if net > 999999999.99;
    status = 'O';
  else;
    total = net;
    status = ' ';
  endif;
endif;

*inlr = *on;
return;
