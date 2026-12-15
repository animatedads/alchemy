.section .rodata.umi_image,"a",@progbits
.global umi_image_start, umi_image_end
umi_image_start:
.incbin "build/boot.umi"
umi_image_end:
.section .note.GNU-stack,"",@progbits
