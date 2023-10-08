%macro NEXT 0
    lodsd
    jmp [eax]
%endmacro

%macro RSPUSH 0
    stosd
%endmacro

; esi -> edi
%macro RSPUSH_IP 0
    mov [edi], esi
    add edi, 4
%endmacro

%macro RSPOP 0
    sub edi, 4
    mov eax, [edi]
%endmacro

%macro RSPOP_IP 0
    sub edi, 4
    mov esi, [edi]
%endmacro

%xdefine TOD 0 ; Top Of Dict
%assign ALIGN 4

XT_OFFSET EQU 16
BODY_OFFSET EQU 20
FLAGS_OFFSET EQU 12
WFLAG_DEFAULT EQU 0
WFLAG_IMMEDIATE EQU 1

%macro DEFCODE 2-3  WFLAG_DEFAULT
    align ALIGN
dic_%1:
    ; Word name
    db %2
    ; Prev word
    dd TOD
    ; Flags
    dd %3
    %xdefine TOD dic_%1
%1: 
    ; Code ptr
    dd $+4
code_%1:
%endmacro

%macro DEFWORD 2-3  WFLAG_DEFAULT
    align ALIGN
dic_%1:
    db %2
    dd TOD
    dd %3
    %xdefine TOD dic_%1
%1:
    dd code_penter
%endmacro

section .text
global _start

DEFCODE pplus, "+       "
    pop eax 
    pop ebx 
    add eax,ebx
    push eax
    NEXT
DEFCODE pdup, "DUP     "
    pop eax 
    push eax
    push eax
    NEXT
DEFCODE prot, "ROT     "
    pop eax
    pop ebx
    pop ecx
    push ebx
    push eax
    push ecx
    NEXT
DEFCODE pdrop, "DROP    "
    pop eax 
    NEXT
DEFCODE prspush, ">R      "
    pop dword [edi]
    add edi,4
    NEXT
DEFCODE prspop, "R>      "
    sub edi,4
    push dword [edi]
    NEXT
DEFCODE pprint, "EMIT    "
    mov eax, 4
    mov ebx, 1
    mov ecx, esp
    mov edx, 1
    int 0x80
    pop eax
    NEXT
DEFCODE pscan, "KEY     "
    lea ecx, charbuf
    mov eax, 3
    mov ebx, 0
    mov edx, 1
    int 0x80
    push dword [ecx]
    NEXT
charbuf dd 0

DEFCODE pwrite, "!       "
    pop eax 
    pop ebx
    mov [eax], ebx
    NEXT
DEFCODE pwritebyte, "C!      "
    pop eax
    pop ebx
    mov byte [eax], bl
    NEXT
DEFCODE pread, "@       "
    pop eax 
    push dword [eax]
    NEXT
DEFCODE preadbyte, "C@      "
    pop ecx
    mov eax, [ecx]
    and eax, 0xFF
    push eax
    NEXT
DEFCODE pfbranch, "BR      "
    add esi, [esi]
    NEXT
DEFCODE p0fbranch, "0=BR    "
    pop eax 
    test eax,eax
    jz code_pfbranch
    lodsd
    NEXT
DEFCODE pn0fbranch, "0!=BR   "
    pop eax 
    test eax,eax
    jnz code_pfbranch
    lodsd
    NEXT
DEFCODE palloc, "ALLOC   "
    mov eax, [vHERE]
    push eax
    add eax, 4
    mov [vHERE], eax
    NEXT
DEFCODE pquit, "QUIT    "
    mov eax, 1
    pop ebx
    syscall
DEFCODE penter, "ENTER   "
    RSPUSH_IP
    add eax, 4
    mov esi, eax
    NEXT
DEFCODE pexit, "EXIT    "
    RSPOP_IP
    NEXT
DEFCODE plit, "LIT     "
    lodsd
    push eax
    NEXT
DEFCODE pdivmod, "/MOD    "
    pop ebx
    pop eax
    xor edx,edx
    div ebx
    push edx
    push eax
    NEXT
DEFCODE pmul, "*       "
    pop ebx
    pop eax
    mul ebx
    push eax
    NEXT
DEFCODE pswap, "SWAP    "
    pop ebx
    pop eax
    push ebx
    push eax
    NEXT
DEFCODE psub, "-       "
    pop ebx
    pop eax
    sub eax, ebx
    push eax
    NEXT
DEFCODE peq, "=       "
    pop eax
    pop ebx
    xor ecx,ecx
    cmp eax, ebx
    setz cl
    push ecx
    NEXT
DEFCODE pless, "<       "
    pop ebx
    pop eax
    xor ecx,ecx
    cmp eax, ebx
    setl cl
    push ecx
    NEXT
DEFCODE pmore, ">       "
    pop ebx
    pop eax
    xor ecx,ecx
    cmp eax, ebx
    setg cl
    push ecx
    NEXT
DEFCODE pneg, "NEGATE  "
    neg dword [esp]
    NEXT

wordbuf:
    wordbuf1 dd 0
    wordbuf2 dd 0

DEFCODE pword, "WORD    "
    call word_code
    push dword [wordbuf2]
    push dword [wordbuf1]
    NEXT

word_code:
    lea ecx, [wordbuf]
    mov dword [wordbuf1], 0x20202020
    mov dword [wordbuf2], 0x20202020
word_loop:
    call word_readch
    cmp byte [ecx], ' '
    je word_end
    jl word_cleanup
    inc ecx
    cmp ecx, wordbuf+8
    jne word_loop
word_cleanup: ; Clean up non-space whitespace
    mov byte [ecx], ' '
word_end:
    cmp ecx, wordbuf ;If first chracter, dont exit
    je word_loop
    ret
word_readch:
    mov eax, 3
    xor ebx, ebx
    mov edx, 1
    int 0x80
    test eax, eax
    jz word_onEOF
    ret
word_onEOF:
    mov byte [vEOF], 1
    mov byte [ecx], ' '
    pop eax ; skip other checks
    ret

DEFCODE pdotword, ".WORD   "
    pop dword [wordbuf1]
    pop dword [wordbuf2]
    call dotword_code
    NEXT

dotword_code:
    lea ecx, wordbuf
    mov eax, 4
    mov ebx, 1
    mov edx, 8
    int 0x80
    ret

digits db "0123456789ABCDEFGHIJKLMNOPQRSTUVWXYZ"

; TODO Negative
DEFCODE pnumber, "NUMBER  "
    pop dword [wordbuf1]
    pop dword [wordbuf2]
    call number_code
    push eax
    NEXT

number_code:
    push ebp
    mov ebp, [vBASE]
    lea ebx, wordbuf
    mov ecx, 8
    xor eax, eax
number_firstchar:
    cmp byte [ebx], ' '
    jle number_invalid
    cmp byte [ebx], '+'
    je number_checkdigit
    cmp byte [ebx], '-'
    jne number_checkdigit
    dec ecx
    inc ebx
number_checkdigit:
    xor edx, edx
    mov dl, [ebx]
    ; BUG: will push 0 for empty str
    cmp dl, ' ' 
    jle number_valid
    ; 0 is always the lower bound
    cmp dl, '0'
    jl number_invalid
    ; Check upper bound
    ; Probably shouldnt use memory addressing here
    cmp dl, byte digits[ebp]
    jg number_invalid
    ; No need for further checks if it's in the first 9
    cmp dl, '9'
    jle number_adddigit 
    ; If it's bigger than 9 and less than A it's invalid, otherwise valid
    cmp dl, 'A'
    jl number_invalid
    sub dl, 'A'-('0'+10)
number_adddigit:
    sub dl, '0'
    ; Multiply by base
    imul eax, ebp
    add eax, edx
    inc ebx
    loop number_checkdigit
number_valid:
    cmp byte [wordbuf], '-'
    jne number_valid_postive
    neg eax
number_valid_postive:
    mov ecx, 1
    pop ebp
    ret
number_invalid:
    mov ecx, 0
    pop ebp
    ret

DEFCODE pfind, "FIND    "
    call find_code
    push eax
    NEXT

find_code:
    call word_code
    mov eax, [vLATEST]
    mov ebx, [wordbuf1]
    mov ecx, [wordbuf2]
find_loop:
    cmp dword [eax], ebx
    jne find_next
    cmp dword [eax+4], ecx
    jne find_next
find_match:
    ret
find_next:
    mov edx, [eax+8]
    mov eax, edx ;Next word
    test eax, eax
    jnz find_loop
find_notfound:
    ret

DEFCODE pendcompile, ";       ", WFLAG_IMMEDIATE
    mov eax, pexit
    call comma_code
    mov dword [vSTATE], STATE_IMMEDIATE
    NEXT

DEFCODE pcomma, ",       "
    pop eax
    call comma_code
    NEXT

comma_code:
    mov ebp, [vHERE]
    mov dword [ebp], eax
    add ebp, 4
    mov [vHERE], ebp
    ret

DEFCODE pbytecomma, "C,      "
    pop eax
    mov ebp, [vHERE]
    mov dword [ebp], eax
    add ebp, 1
    mov [vHERE], ebp
    NEXT

DEFCODE pcreate, "CREATE  ", WFLAG_IMMEDIATE
    pop dword [wordbuf1]
    pop dword [wordbuf2]
    call create_code
    NEXT

create_code:
    mov ebp, [vHERE]
    ; Word name
    mov eax, [wordbuf1]
    mov [ebp], eax
    add ebp, 4
    mov eax, [wordbuf2]
    mov [ebp], eax
    add ebp, 4
    ; Set previous address
    mov eax, [vLATEST]
    mov [ebp], eax
    add ebp, 4
    ; Set flags
    mov dword [ebp], WFLAG_DEFAULT
    add ebp, 4
    ; LATEST <- HERE (start of new word)
    mov eax, [vHERE]
    mov [vLATEST], eax 
    ; Update HERE
    mov [vHERE], ebp
    ret

DEFCODE pinterp, "INTERP  "
interpret_handleword:
    mov eax, [vSTATE]
    cmp eax, STATE_COMPILE
    je interpret_compile
interpret_immediate:
    call find_code
    test eax, eax
    jz interpret_immediate_number
interpret_immediate_word:
    add eax, XT_OFFSET
    jmp [eax]
interpret_immediate_number:
    call number_code 
    test ecx, ecx
    jz interpret_error
    push eax
    NEXT 
interpret_compile:
    call find_code
    test eax, eax
    jz interpret_compile_number
interpret_compile_word:
    test dword [eax + FLAGS_OFFSET], WFLAG_IMMEDIATE
    jnz interpret_immediate_word

    add eax, XT_OFFSET
    call comma_code
    NEXT
interpret_compile_number:
    call number_code
    test ecx, ecx
    jz interpret_error
    ; Store num
    mov ecx, eax
    ; Write number marker
    mov eax, plit
    call comma_code
    ; Write number
    mov eax, ecx
    call comma_code
    NEXT
interpret_error:
    push dword [wordbuf1]
    push dword [wordbuf2]
    call dotword_code
    push 1
    jmp code_pquit

DEFCODE pimmediate, "IMMED   ", WFLAG_IMMEDIATE
    mov eax, [vLATEST]
    ; TODO Make or later
    mov dword [eax+FLAGS_OFFSET], WFLAG_IMMEDIATE
    NEXT

DEFCODE plbrac, "[       ", WFLAG_IMMEDIATE
    mov dword [vSTATE], STATE_IMMEDIATE
    NEXT
DEFCODE prbrac, "]       "
    mov dword [vSTATE], STATE_COMPILE
    NEXT

DEFWORD pcompile, ":       "
    dd pword
    dd pcreate
    dd plit, code_penter
    dd pcomma
    dd prbrac
    dd pexit

DEFCODE pctick, "[']     "
    lodsd
    push eax
    NEXT

; Compile time ptick
DEFCODE ptick, "'       "
    call find_code
    test eax, eax
    jz ptick_error
    add eax, XT_OFFSET
    push eax
    NEXT
ptick_error:
    push 1
    jmp pquit

; TODO check proper name
DEFCODE pexecute, "EXECUTE "
    pop eax
    jmp [eax]

; Can probably be redefined as variables
DEFCODE piseof, "EOF?    "
    push dword [vEOF]
    NEXT

DEFCODE platest, "LATEST  "
    push dword vLATEST
    NEXT

DEFCODE phere, "HERE    "
    push dword vHERE
    NEXT

DEFCODE pbase, "BASE    "
    push dword vBASE
    NEXT

DEFCODE ptodigit, "TODIGIT "
    pop ebx
    push dword digits[ebx]
    NEXT

DEFCODE pinvert, "INVERT  "
    not dword [esp]
    NEXT

DEFCODE prshift, "RSHIFT  "
    pop ecx
    shr dword [esp], cl
    NEXT

DEFCODE plshift, "LSHIFT  "
    pop ecx
    shl dword [esp], cl
    NEXT

DEFCODE pand, "AND     "
    pop eax
    and dword [esp], eax
    NEXT
DEFCODE pxor, "XOR     "
    pop eax
    XOR dword [esp], eax
    NEXT

DEFWORD ptocfa, ">CFA    "
    dd plit, XT_OFFSET, pplus, pexit
DEFWORD ptobody, ">BODY   "
    dd plit, BODY_OFFSET-XT_OFFSET
    dd pplus, pexit

; Push space char
DEFWORD pspace, "BL      "
    dd plit, 0x20, pexit

; Push new line char
DEFWORD pnewline, "NL      "
    dd plit, 0x0A, pexit

DEFWORD pmain, "MAIN    "
    dd plit
    dd 42
    dd pinterp
    dd piseof
    dd p0fbranch
    dd -12
    dd plit
    dd 0
    dd pquit

;;; Program setup
_start:
    mov edi, rstack
    mov esi, pmain
    mov eax, pmain
    jmp code_penter
    ;NEXT

section .data
rstack:
    TIMES 256 dd 0

STATE_IMMEDIATE EQU 0
STATE_COMPILE EQU 1

vSTATE dd STATE_IMMEDIATE

vBASE dd 10
vEOF dd 0
vLATEST dd TOD
vHERE dd userdata

userdata:
TIMES 2048 dd 0
