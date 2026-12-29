; blocks.asm - a copy in blocks of 64 KiB, written out as loops: the program Tom Dyer described for virtual commands.
; Architecture: Tom Dyer.  Code: Claude (Fable 5.2).
;   rexx asm.rex run examples/blocks.asm                   16 MiB, each block in one snap
;   rexx asm.rex run examples/blocks.asm --virtcomm off    every instruction of every turn (about 100 million steps: use --steps)
BLOCK   equ 65536
BLOCKS  equ 256
section .bss
from:   resb BLOCK*BLOCKS
to:     resb BLOCK*BLOCKS
section .text
global _start
_start:
        lea rdi, [from]             ; a pattern in the source: one quadword for each place
        mov rcx, BLOCK*BLOCKS/8
.fill:  mov [rdi], rcx
        add rdi, 8
        dec rcx
        jnz .fill
        lea rsi, [from]
        lea rdi, [to]
        mov edx, BLOCKS
.block: mov ecx, BLOCK              ; one block, byte for byte
.byte:  mov al, [rsi]
        mov [rdi], al
        inc rsi
        inc rdi
        dec ecx
        jnz .byte
        dec edx
        jnz .block
        mov rax, [to+BLOCK*BLOCKS-8]    ; the last quadword that was copied: 1
        mov edi, eax
        mov eax, 60
        syscall
