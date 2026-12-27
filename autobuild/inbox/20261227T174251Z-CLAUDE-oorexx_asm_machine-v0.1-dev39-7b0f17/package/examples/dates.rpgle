**FREE
// dates.rpgle - RPG IV dates: durations, the end of a month, the time between two dates, a wrong date.
// Run:  rexx asm.rex run examples/dates.rpgle
dcl-s invoice date inz(d'2024-01-31');
dcl-s due date;
dcl-s paid date;
dcl-s i int(10);
dcl-s typed varchar(10);

for i = 1 to 3;
  due = invoice + %months(i);            // the 31st, or the last day of a shorter month
  dsply ('instalment ' + %char(i) + ' due ' + %char(due));
endfor;

paid = due + %days(17);
dsply ('paid ' + %char(paid) + ', ' + %char(%diff(paid : due : *days)) + ' days late');
dsply (%char(%diff(paid : invoice : *months)) + ' months after the invoice of ' + %char(%subdt(invoice : *years)));

typed = '2024-02-30';
monitor;
  due = %date(typed);
on-error 112;
  dsply (typed + ' is no date, status ' + %char(%status));
endmon;
*inlr = *on;
