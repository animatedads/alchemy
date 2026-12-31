; strings.asm - x86-64 Linux: reverse a string in place, then print it
section .data
text:   db "samxxeR yrreM", 10
length  equ $ - text - 1

section .text
global _start
_start:
        lea rsi, [text]            ; left end
        lea rdi, [text + length - 1]
.swap:  cmp rsi, rdi
        jae .done
        mov al, [rsi]
        mov bl, [rdi]
        mov [rsi], bl
        mov [rdi], al
        inc rsi
        dec rdi
        jmp .swap
.done:  mov eax, 1                 ; write(1, text, length+1)
        mov edi, 1
        lea rsi, [text]
        mov edx, length + 1
        syscall
        mov eax, 60                ; exit(0)
        xor edi, edi
        syscall
