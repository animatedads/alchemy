; faulty.asm - three classic mistakes. Fix one, run again, meet the next.
section .data
numbers: dd 10, 20, 30, 40
count    equ ($ - numbers) / 4

section .text
main:   push rbx
        xor ecx, ecx
.next:  add ebx, [numbers + rcx*4]   ; 1. EBX never got a first value
        inc rcx
        cmp rcx, count
        jne .next
        mov eax, ebx
        mov ebx, count
        div ebx                      ; 2. EDX is the upper half of the dividend
        ret                          ; 3. RBX is still on the stack
