.section .rodata
.global native_image_begin,native_image_end
native_image_begin:
.incbin "evidence/dev14/rexx-r13938.img"
native_image_end:
.section .note.GNU-stack,"",@progbits
