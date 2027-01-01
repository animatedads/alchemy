**FREE
// free.rpgle - RPG IV in free form: a qualified data structure, characters of varying length, FOR, SELECT.
// Run:  rexx asm.rex run examples/free.rpgle
ctl-opt dftactgrp(*no);
dcl-c LIMIT 4;
dcl-s i int(10);
dcl-s line varchar(40);
dcl-ds range qualified;
  low  packed(5:1) inz(99.5);
  high packed(5:1) inz(-99.5);
  sum  packed(7:1) inz;        // without INZ a subfield holds blanks, and adding to it is a decimal data error
end-ds;
dcl-s reading packed(5:1);

for i = 1 to LIMIT;
  select;
    when i = 1;
      reading = 12.5;
    when i = 2;
      reading = -3;
    other;
      reading = i * 2.5;
  endsl;
  exsr take;
  line += %char(reading);      // a comment; behind the statement
  if i < LIMIT;
    line += ' ';
  endif;
endfor;
dsply line;
dsply ('low ' + %char(range.low) + ' high ' + %char(range.high));
dsply ('sum ' + %char(range.sum) + ' in ' + %char(%len(line)) + ' characters');
*inlr = *on;
return;

begsr take;
  range.sum += reading;
  if reading < range.low;
    range.low = reading;
  endif;
  if reading > range.high;
    range.high = reading;
  endif;
endsr;
