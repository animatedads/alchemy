.section .rodata,"a",@progbits
.balign 4096
.global rom_a_start,rom_a_end,rom_b_start,rom_b_end
rom_a_start: .incbin "build/rom-a.so"
rom_a_end:
.balign 4096
rom_b_start: .incbin "build/rom-b.so"
rom_b_end:
.section .note.GNU-stack,"",@progbits
