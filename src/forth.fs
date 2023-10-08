: SPACE BL EMIT ;
: CR NL EMIT ;

: BEGIN HERE @ ; IMMED
: UNTIL
    ['] 0=BR ,
    HERE @ - ,
; IMMED

: \ BEGIN KEY NL = UNTIL ;

\ Single line comments implemented

\ NOTE: Relies on current 2 dword per word implementation
\ Instead of using proper strings
: [CHAR]
    ['] LIT ,
    WORD SWAP DROP 255 AND ,
; IMMED

: ( BEGIN KEY [CHAR] ) = UNTIL ; IMMED

( Multiline comments implemented )

: / /MOD SWAP DROP ;
: MOD /MOD DROP ;

: <> = 1 SWAP - ;
: 0= 0 = ;
: 0<> 0 <> ;
: 0< 0 < ;
: 0> 0 > ;
: 1- 1 - ;
: 1+ 1 + ;
: 2* 1 LSHIFT ;
: 2/ 1 RSHIFT ;

: IF
    ['] 0=BR ,
    HERE @
    0 ,
; IMMED

: ELSE
    ['] BR ,
    HERE @
    0 ,
    SWAP
    DUP HERE @ SWAP -
    SWAP !
; IMMED

: THEN
    DUP HERE @ SWAP -
    SWAP !
; IMMED

: SPACES BEGIN SPACE 1- DUP 0= UNTIL ;

: .
    DUP 0= IF TODIGIT EMIT SPACE EXIT THEN
    DUP 0< IF [CHAR] - EMIT NEGATE THEN
    -1 SWAP
    BEGIN BASE @ /MOD DUP 0= UNTIL
    DROP
    BEGIN TODIGIT EMIT DUP -1 = UNTIL
    DROP SPACE
;

: ? @ . ;

: DECIMAL 10 BASE ! ;
: HEX 16 BASE ! ;
: OCT 8 BASE ! ;
: BIN 2 BASE ! ;

\ String words
\ Char size is 1
: CHARS ;
: CHAR+ 1 + ;

\ TODO Doesnt work in compile mode
: S"
    HERE @ DUP
    BEGIN
        KEY
        DUP [CHAR] " <> IF DUP C, THEN
        [CHAR] " = UNTIL
    HERE @ SWAP -
; IMMED

: TYPE
    BEGIN SWAP DUP C@ EMIT CHAR+ SWAP 1- DUP 0= UNTIL
;

\ Math words
: ABS DUP 0< IF 0 SWAP - THEN ;

\ Stack words
: 2DROP DROP DROP ;
\ These should probably be system words
: 2DUP SWAP DUP ROT DUP >R SWAP R> ;

: OVER 2DUP DROP ;

: 2SWAP SWAP >R >R SWAP R> R> ;

