/* JSONFLAT - flat-object JSON parser/emitter for BREXX/370 on MVS 3.8j.
   Architecture: Tom Dyer. Code: Muse. Classic REXX only: no ooRexx,
   no classes, stems and PARSE. Flat objects only - nested JSON belongs
   on the host side of the boundary (see README). Values: strings,
   numbers, true/false/null as the words TRUE FALSE NULL.
   Usage:
     CALL JSONPARSE '{"id":42,"customer":"ACME","paid":true}'
     SAY JSONGET('customer')          -> ACME
     CALL JSONSET 'status', 'SHIPPED'
     SAY JSONEMIT()                   -> {"id":42,...,"status":"SHIPPED"}
   Code page warning: braces { } are C0/D0 in both CP037 and CP1047,
   but [ ] and ^ differ. This guest code uses no [ ] in its own text
   beyond string literals; if brackets arrive mangled, the converter
   used the wrong code page - fix the converter, not this program. */
RETURN /* library: including this file after main code is safe */
JSONPARSE: PROCEDURE EXPOSE JSON. JSONKEYS
  PARSE ARG TEXT
  DROP JSON.; JSONKEYS = ''
  TEXT = STRIP(TEXT)
  IF LEFT(TEXT,1) \= '{' | RIGHT(TEXT,1) \= '}' THEN
    RETURN 'JSONG-001 not a flat JSON object'
  TEXT = SUBSTR(TEXT,2,LENGTH(TEXT)-2)
  DO WHILE STRIP(TEXT) \= ''
    PARSE VAR TEXT '"' KEY '"' ':' REST
    IF KEY = '' THEN RETURN 'JSONG-002 bad key'
    REST = STRIP(REST)
    IF LEFT(REST,1) = '"' THEN DO
      /* string value: scan for closing quote, honour backslash */
      VAL = ''; I = 2
      DO WHILE I <= LENGTH(REST)
        C = SUBSTR(REST,I,1)
        IF C = '\' THEN DO
          N = SUBSTR(REST,I+1,1)
          SELECT
            WHEN N = 'n' THEN VAL = VAL || '0A'X
            WHEN N = 't' THEN VAL = VAL || '09'X
            OTHERWISE VAL = VAL || N
          END
          I = I + 2
        END
        ELSE IF C = '"' THEN LEAVE
        ELSE DO; VAL = VAL || C; I = I + 1; END
      END
      TEXT = SUBSTR(REST,I+1)
    END
    ELSE DO
      PARSE VAR REST VAL ',' TEXT
      VAL = STRIP(VAL)
      IF POS('{',VAL) > 0 | POS('[',VAL) > 0 THEN
        RETURN 'JSONG-003 nested value for' KEY '- host side only'
    END
    TEXT = STRIP(TEXT)
    IF LEFT(TEXT,1) = ',' THEN TEXT = SUBSTR(TEXT,2)
    UKEY = TRANSLATE(KEY)
    JSON.UKEY = VAL
    JSONKEYS = JSONKEYS KEY
  END
  RETURN 'OK'

JSONGET: PROCEDURE EXPOSE JSON.
  PARSE ARG KEY
  UKEY = TRANSLATE(KEY)
  IF SYMBOL('JSON.'UKEY) = 'VAR' THEN RETURN JSON.UKEY
  RETURN ''

JSONSET: PROCEDURE EXPOSE JSON. JSONKEYS
  PARSE ARG KEY, VAL
  UKEY = TRANSLATE(KEY)
  IF SYMBOL('JSON.'UKEY) \= 'VAR' THEN JSONKEYS = JSONKEYS KEY
  JSON.UKEY = VAL
  RETURN 'OK'

JSONEMIT: PROCEDURE EXPOSE JSON. JSONKEYS
  OUT = '{'
  DO I = 1 TO WORDS(JSONKEYS)
    KEY = WORD(JSONKEYS,I); UKEY = TRANSLATE(KEY); VAL = JSON.UKEY
    IF I > 1 THEN OUT = OUT || ','
    OUT = OUT || '"' || KEY || '":'
    IF DATATYPE(VAL,'N') THEN OUT = OUT || VAL
    ELSE IF TRANSLATE(VAL) = 'TRUE' THEN OUT = OUT || 'true'
    ELSE IF TRANSLATE(VAL) = 'FALSE' THEN OUT = OUT || 'false'
    ELSE IF TRANSLATE(VAL) = 'NULL' THEN OUT = OUT || 'null'
    ELSE OUT = OUT || '"' || JSONESC(VAL) || '"'
  END
  RETURN OUT || '}'

JSONESC: PROCEDURE
  PARSE ARG S; OUT = ''
  DO I = 1 TO LENGTH(S)
    C = SUBSTR(S,I,1)
    SELECT
      WHEN C = '"' THEN OUT = OUT || '\"'
      WHEN C = '\' THEN OUT = OUT || '\\'
      OTHERWISE OUT = OUT || C
    END
  END
  RETURN OUT
