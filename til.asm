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
DEFCODE pprint, "EMIT    "
    mov eax, 4
    mov ebx, 1
    mov ecx, esp
    mov edx, 1
    int 0x80
    pop eax
    NEXT
DEFCODE pscan, ",       "
    pop eax 
    ; TODO
    NEXT
DEFCODE pwrite, "!       "
    pop eax 
    ; TODO
    NEXT
DEFCODE pread, "@       "
    pop eax 
    ; TODO
    NEXT
DEFCODE pfbranch, "FBR     "
    lodsd
    add esi, eax
    NEXT
DEFCODE pbbranch, "BBR     "
    lodsd
    sub esi, eax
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
    pop eax 
    ; TODO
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
DEFCODE psub, "SUB     "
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

DEFCODE pword, "WORD    "
    call word_code
    push dword [wordbuf1]
    push dword [wordbuf2]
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
    ret
word_readch:
    mov eax, 3
    mov ebx, 0
    mov edx, 1
    int 0x80
    ret
wordbuf:
    wordbuf1 dd 0
    wordbuf2 dd 0

DEFCODE pinterpret, "FINDWORD"
    call getw_code
    push eax
    NEXT

getw_code:
    call word_code
    mov eax, [TOP]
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
    add eax, 12
    jmp [eax]
; TODO Negative
replword_checknumber:
    lea ebx, wordbuf
    mov ecx, 8
    xor eax, eax
replword_checkdigit:
    xor edx, edx
    mov dl, [ebx]
    cmp dl, ' '
    jle replword_end
    cmp dl, '0'
    jl replword_unknownword
    cmp dl, '9'
    jg replword_unknownword
    sub dl, '0'
    imul eax, 10
    add eax, edx
    inc ebx
    loop replword_checkdigit
replword_end:
    push eax
    NEXT
replword_unknownword:
    push 1
    jmp code_pquit

; Can probably be done better with intermediate support
DEFCODE pendcompile, ";       "
    NEXT
    
; TODO Deduplicate
DEFCODE pcompile, ":       "
    mov ebp, [freepos]
compile_header:
    call getw_code
    ; Word name
    mov eax, [wordbuf1]
    mov [ebp], eax
    add ebp, 4
    mov eax, [wordbuf2]
    mov [ebp], eax
    add ebp, 4
    ; Set previous address
    mov eax, [TOP]
    mov [ebp], eax
    add ebp, 4
    ; TOP <- Freepos (start of new word)
    mov eax, [freepos]
    mov [TOP], eax 
    ; Set code word
    mov dword [ebp], code_penter
    add ebp, 4
handle_word:
    call getw_code
    test eax, eax
    jz compile_checknumber
compile_handlecode:
    add eax, 12
    cmp eax, pendcompile
    je compile_end
    mov [ebp], eax
    add ebp, 4
    jmp handle_word
; TODO Negative
compile_checknumber:
    lea ebx, wordbuf
    mov ecx, 8
    xor eax, eax
compile_checkdigit:
    xor edx, edx
    mov dl, [ebx]
    cmp dl, ' '
    jle compile_numend
    cmp dl, '0'
    jl compile_unknownword
    cmp dl, '9'
    jg compile_unknownword
    sub dl, '0'
    imul eax, 10
    add eax, edx
    inc ebx
    loop compile_checkdigit
compile_numend:
    ;mov dword [ebp], plit
    ;add ebp, 4
    mov [ebp], eax
    add ebp, 4
    jmp handle_word
compile_unknownword:
    push 1
    jmp code_pquit
compile_end:
    ; Update free position
    mov dword [ebp], pexit
    add ebp, 4
    mov [freepos], ebp
    NEXT
    

DEFWORD ptodigit, "TODIGIT "
    dd plit
    dd 0x30
    dd pplus
    dd pexit

DEFWORD pspace, "SPACE   "
    dd plit
    dd 0x20
    dd pprint
    dd pexit

DEFWORD pnewline, "NL      "
    dd plit
    dd 0x0A
    dd pprint
    dd pexit

DEFWORD pdot, ".       "
    dd pdup
    dd plit
    dd 0
    dd peq
    dd p0fbranch
    dd 12
    dd ptodigit
    dd pprint
    dd pexit

    dd plit
    dd -1
    dd pswap

    dd plit
    dd 10
    dd pdivmod
    dd pdup
    dd pn0bbranch
    dd 24
    dd pdrop

    dd ptodigit
    dd pprint
    dd pdup
    dd plit
    dd -1
    dd peq
    dd p0bbranch
    dd 32
    dd pdrop
    dd pspace
    dd pexit


DEFWORD ptest2, "TEST2   "
    dd plit
    dd 0
    dd ptodigit
    dd pprint
    dd plit
    dd 1
    dd psub
    dd pdup
    dd pn0bbranch
    dd 40
    dd pexit

DEFWORD pmain, "MAIN    "
    ;dd plit
    ;dd 03
    ;dd plit
    ;dd 10
    ;dd pdivmod
    ;dd ptodigit
    ;dd pprint
    ;dd ptodigit
    ;dd pprint
    ;dd plit
    ;dd 0
    ;dd pquit
    dd plit
    dd 42
    dd pcode
    dd pbbranch
    dd 12
    dd plit
    dd 0
    dd pquit

    dd plit
    dd 54322
    dd pdot
    dd plit
    dd 0
    dd pdot
    dd plit
    dd 0
    dd pquit
    
TOP dd TOD

rstack:
    TIMES 256 dd 0

_start:
    mov edi, rstack
    mov esi, pmain
    mov eax, pmain
    jmp code_penter
    ;NEXT

section .data
freepos dd userdata
userdata:
TIMES 2048 dd 0
