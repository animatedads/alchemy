/* ABI thunks only. All behaviour is defined by ApiEnvironment.cls. */
.text
.macro api name, number
.globl \name
.type \name,@function
\name:
 mov $\number,%eax
 syscall
 ret
.size \name, .-\name
.endm
api malloc,9000
api calloc,9001
api realloc,9002
api free,9003
api memcpy,9004
api memmove,9005
api memset,9006
api strlen,9007
api strcpy,9008
api strcat,9009
.section .note.GNU-stack,"",@progbits
