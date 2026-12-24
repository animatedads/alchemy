/* These thunks are ONLY for the virtual execution environment. */
.text
.macro io name,number
.globl \name
.type \name,@function
\name:
 mov $\number,%eax
 syscall
 ret
.size \name, .-\name
.endm
io open,9100
io read,9101
io write,9102
io close,9103
io lseek,9104
io socket,9105
io connect,9106
io recv,9107
io send,9108
io poll,9109
io __errno_location,9110
.section .note.GNU-stack,"",@progbits
