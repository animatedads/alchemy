**FREE
// guard.rpgle - RPG IV: MONITOR groups, the status of an error, and an error that comes back from a procedure.
// Run:  rexx asm.rex run examples/guard.rpgle
dcl-s stock packed(3:0) inz(990);
dcl-s price packed(7:2);
dcl-s i int(10);
dcl-s line varchar(50);

// A number too large for its field is status 103.
monitor;
  stock += 25;
  dsply 'not shown';
on-error 103;
  dsply ('stock stays ' + %char(stock) + ', status ' + %char(%status));
endmon;

// The error happens in the procedure, and nothing there takes it: for the caller the call has failed, status 202.
for i = 2 downto 0;
  monitor;
    price = share(100 : i);
    line = %char(i) + ' parts of ' + %char(price);
  on-error 202;
    line = %char(i) + ' parts: no division, status ' + %char(%status);
  on-error;
    line = 'another error';
  endmon;
  dsply line;
endfor;
*inlr = *on;
return;

dcl-proc share;
  dcl-pi *n packed(7:2);
    amount packed(7:2) value;
    parts  int(10) value;
  end-pi;
  return amount / parts;
end-proc;
