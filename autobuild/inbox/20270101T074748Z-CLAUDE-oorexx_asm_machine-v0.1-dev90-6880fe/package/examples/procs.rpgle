**FREE
// procs.rpgle - RPG IV procedures: values and references, a procedure that calls itself, fields of one call.
// Run:  rexx asm.rex run examples/procs.rpgle
dcl-s moves int(10);
dcl-s line varchar(50);

hanoi(4 : 'A' : 'C' : 'B' : moves);
dsply ('4 discs: ' + %char(moves) + ' moves');
dsply ('gcd(1071, 462) = ' + %char(gcd(1071 : 462)));
line = stars(3) + ' ' + stars(5);
dsply line;
*inlr = *on;
return;

// Towers of Hanoi: the number of moves comes back through a parameter by reference.
dcl-proc hanoi;
  dcl-pi *n;
    discs int(10) value;
    from  char(1) value;
    to    char(1) value;
    via   char(1) value;
    count int(10);
  end-pi;
  if discs = 0;
    return;
  endif;
  hanoi(discs - 1 : from : via : to : count);
  count += 1;
  hanoi(discs - 1 : via : to : from : count);
end-proc;

// Euclid by subtraction: the procedure calls itself.  (A division in an expression is no whole number in RPG.)
dcl-proc gcd;
  dcl-pi *n int(10);
    a int(10) value;
    b int(10) value;
  end-pi;
  if b = 0;
    return a;
  endif;
  if a < b;
    return gcd(b : a);
  endif;
  return gcd(a - b : b);
end-proc;

// A field of the procedure has its first value at every call.
dcl-proc stars;
  dcl-pi *n varchar(20);
    n int(10) value;
  end-pi;
  dcl-s text varchar(20);
  dcl-s i int(10);
  for i = 1 to n;
    text += '*';
  endfor;
  return text;
end-proc;
