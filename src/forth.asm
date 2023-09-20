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

%macro DEFCODE 2
    align ALIGN
dic_%1:
    db %2
    dd TOD
    %xdefine TOD dic_%1
%1: 
    dd $+4
code_%1:
%endmacro

XT_OFFSET EQU 12

%macro DEFWORD 2
    align ALIGN
dic_%1:
    db %2
    dd TOD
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
DEFCODE pdrop, "DROP    "
    pop eax 
    NEXT
DEFCODE prspush, ">R      "
    pop dword [edi]
    add edi,4
    NEXT
DEFCODE prspop, "<R      "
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
DEFCODE pscan, "SCAN    "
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
DEFCODE pread, "@       "
    pop eax 
    push dword [eax]
    NEXT
DEFCODE pfbranch, "FBR     "
    add esi, [esi]
    NEXT
DEFCODE pbbranch, "BBR     "
    sub esi, [esi]
    NEXT
DEFCODE p0fbranch, "0=FBR   "
    pop eax 
    test eax,eax
    jz code_pfbranch
    lodsd
    NEXT
DEFCODE p0bbranch, "0=BBR   "
    pop eax 
    test eax,eax
    jz code_pbbranch
    lodsd
    NEXT
DEFCODE pn0bbranch, "0!=BBR  "
    pop eax 
    test eax,eax
    jnz code_pbbranch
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
    lea ecx, wordbuf
    mov eax, 4
    mov ebx, 1
    mov edx, 8
    int 0x80
    NEXT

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
    mov ecx, 1
    pop ebp
    ret
number_invalid:
    mov ecx, 0
    pop ebp
    ret

DEFCODE pinterpret, "FINDWORD"
    call getw_code
    push eax
    NEXT

getw_code:
    call word_code
    mov eax, [vLATEST]
    mov ebx, [wordbuf1]
    mov ecx, [wordbuf2]
getw_loop:
    cmp dword [eax], ebx
    jne getw_next
    cmp dword [eax+4], ecx
    jne getw_next
getw_match:
    ret
getw_next:
    mov edx, [eax+8]
    mov eax, edx ;Next word
    test eax, eax
    jnz getw_loop
getw_notfound:
    ret

DEFCODE pcode, "REPLWORD"
    call getw_code
    test eax, eax
    jz replword_checknumber
    add eax, XT_OFFSET
    jmp [eax]
replword_checknumber:
    call number_code
    test ecx,ecx
    jz replword_unknownword
replword_pushword:
    push eax
    NEXT
replword_unknownword:
    push 1
    jmp code_pquit

; Can probably be done better with intermediate support
DEFCODE pendcompile, ";       "
    NEXT

DEFCODE pcomma, ",       "
    mov ebp, [vHERE]
    pop eax
    mov dword [ebp], eax
    add ebp, 4
    mov [vHERE], ebp
    NEXT

DEFCODE pcreate, "CREATE  "
    mov ebp, [vHERE]
    call create_code
    NEXT

create_code:
    call word_code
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
    ; LATEST <- HERE (start of new word)
    mov eax, [vHERE]
    mov [vLATEST], eax 
    ; Set code word
    mov dword [ebp], code_penter
    add ebp, 4
    ret

; TODO Deduplicate
DEFCODE pcompile, ":       "
    mov ebp, [vHERE]
    call create_code
compile_handleword:
    call getw_code
    test eax, eax
    jz compile_checknumber
compile_handlecode:
    add eax, XT_OFFSET
    cmp eax, pendcompile
    je compile_end
    mov [ebp], eax
    add ebp, 4
    jmp compile_handleword
compile_checknumber:
    call number_code
    test ecx, ecx
    jz compile_unknownword
compile_compilenumber:
    ; Disabled since commands like branch dont work if we dont have a way to
    ; put numbers in the thread.
    ; mov dword [ebp], plit
    ; add ebp, 4
    mov [ebp], eax
    add ebp, 4
    jmp compile_handleword
compile_unknownword:
    push 1
    jmp code_pquit
compile_end:
    ; Update free position
    mov dword [ebp], pexit
    add ebp, 4
    mov [vHERE], ebp
    NEXT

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

DEFWORD pspace, "SPACE   "
    dd plit, 0x20, pprint, pexit

DEFWORD pnewline, "NL      "
    dd plit, 0x0A, pprint, pexit

DEFWORD pdot, ".       "
    ; Check if 0, end early if yes
    dd pdup
    dd plit
    dd 0
    dd peq
    dd p0fbranch
    dd 20
    dd ptodigit
    dd pprint
    dd pspace
    dd pexit
    ; Add -1 as marker for end of digits
    dd plit
    dd -1
    dd pswap
    ; Continually divide by BASE until we reach 0
    dd pbase
    dd pread
    dd pdivmod
    dd pdup
    dd pn0bbranch
    dd 20
    dd pdrop
    ; Print each digit until we reach -1
    dd ptodigit
    dd pprint
    dd pdup
    dd plit
    dd -1
    dd peq
    dd p0bbranch
    dd 28
    dd pdrop
    dd pspace
    dd pexit
    

DEFWORD ptest2, "STARS   "
    dd plit
    dd '*'
    dd pprint
    dd plit
    dd 1
    dd psub
    dd pdup
    dd pn0bbranch
    dd 32
    dd pexit

DEFWORD pmain, "MAIN    "
    dd plit
    dd 42
    dd pcode
    dd piseof
    dd p0bbranch
    dd 12
    dd plit
    dd 0
    dd pquit
    

_start:
    mov edi, rstack
    mov esi, pmain
    mov eax, pmain
    jmp code_penter
    ;NEXT

section .data
rstack:
    TIMES 256 dd 0

vBASE dd 10
vEOF dd 0
vLATEST dd TOD
vHERE dd userdata

userdata:
TIMES 2048 dd 0
