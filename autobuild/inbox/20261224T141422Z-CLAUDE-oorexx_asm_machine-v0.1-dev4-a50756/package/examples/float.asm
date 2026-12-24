; float.asm - x86-64 with SSE2: the mean of four numbers, and their largest
main:   movapd  xmm0, [nums]
        addpd   xmm0, [nums+16]     ; two sums at once
        movapd  xmm1, xmm0
        unpckhpd xmm1, xmm1
        addsd   xmm0, xmm1
        mulsd   xmm0, [quarter]     ; 2.625
        movsd   xmm2, [nums]
        maxsd   xmm2, [nums+8]
        maxsd   xmm2, [nums+16]
        maxsd   xmm2, [nums+24]     ; 5.5
        addsd   xmm0, xmm2
        cvttsd2si eax, xmm0         ; 8
        ret
section .rodata
align 16
nums:   dq 0x3FF0000000000000, 0x4016000000000000, 0x4000000000000000, 0x4000000000000000   ; 1.0 5.5 2.0 2.0
quarter: dq 0x3FD0000000000000                                                             ; 0.25
