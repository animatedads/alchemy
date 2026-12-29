@ blink.m3 - STM32F103: SysTick turns the lamp on PC13 round every 8000 clocks (1 ms at 8 MHz); after ten times the program ends.
@ Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
        .vector SysTick, tick
main:   ldr   r0, =RCC_APB2ENR
        ldr   r1, [r0]
        orr   r1, #RCC_APB2ENR_IOPCEN       @ first the clock of the port
        str   r1, [r0]
        ldr   r4, =GPIOC_CRH
        ldr   r1, [r4]
        bic   r1, #0x00F00000
        orr   r1, #0x00200000               @ PC13: output, 2 MHz
        str   r1, [r4]
        ldr   r5, =turned                   @ how often it was turned
        movs  r1, #0
        str   r1, [r5]                      @ the RAM holds nothing after power-on
        ldr   r0, =SYST_CSR
        ldr   r1, =7999
        str   r1, [r0, #4]                  @ SYST_RVR
        movs  r1, #7                        @ on, with interrupt, at the clock of the core
        str   r1, [r0]
wait:   wfi
        ldr   r1, [r5]
        cmp   r1, #10
        blo   wait
        cpsid i
stop:   b     stop

tick:   ldr   r2, =GPIOC_ODR
        ldr   r3, [r2]
        eor   r3, #1 << 13
        str   r3, [r2]
        ldr   r2, =turned
        ldr   r3, [r2]
        adds  r3, #1
        str   r3, [r2]
        bx    lr

        .bss
turned: .space 4
