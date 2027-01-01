**FREE
// STOCKWEB - a page made by RPG: /cgi-bin/STOCKWEB.PGM?item
CTL-OPT DFTACTGRP(*NO);
DCL-PR QtmhGetEnv EXTPROC('QtmhGetEnv');
  receiver POINTER VALUE;
  receiverLen INT(10) CONST;
  responseLen POINTER VALUE;
  variable POINTER VALUE;
  variableLen INT(10) CONST;
  error POINTER VALUE;
END-PR;
DCL-PR QtmhWrStout EXTPROC('QtmhWrStout');
  data POINTER VALUE;
  dataLen INT(10) CONST;
  error POINTER VALUE;
END-PR;
DCL-S query CHAR(100) INZ;
DCL-S name CHAR(20) INZ('QUERY_STRING');
DCL-S length CHAR(4);
DCL-S page CHAR(200);
DCL-S nl CHAR(1) INZ(X'15');
DCL-S error CHAR(16);
// bytes provided: 16, so that an error comes back here
error = X'00000010000000000000000000000000';
QtmhGetEnv(%ADDR(query) : 100 : %ADDR(length) : %ADDR(name) : 12 : %ADDR(error));
page = 'Content-Type: text/html; charset=utf-8' + nl + nl + '<p>You asked for ' + %TRIM(query) + '</p>' + nl;
QtmhWrStout(%ADDR(page) : %LEN(%TRIMR(page)) : %ADDR(error));
*INLR = *ON;
RETURN;
