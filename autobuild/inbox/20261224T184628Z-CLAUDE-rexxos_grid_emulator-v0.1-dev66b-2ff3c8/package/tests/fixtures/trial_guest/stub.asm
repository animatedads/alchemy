; What a guest must do to read UMICFG01, as 124 bytes laid over a TEST COPY of the published guest's template.
; Architecture: Tom Dyer.  Guest: ChatGPT.  This stub: Claude (Opus 5.6), 24 Dec 2026.  nasm -f bin stub.asm
; In the guest's own source this is a dozen lines of C++ in eh_host_main (README, dev66); the stub exists so that the parent
; and the libraries can be tested before the guest's owner has made that change.
bits 64
org 0x24F1000
RECORD equ 0x27FF000
heap_init equ 0x401500          ; umi::Heap::init(void*, unsigned long)
bind_libs equ 0x4076f0          ; umi::bind_libraries(umi::StaticLibrary const*, unsigned long)
heap:                           ; rdi heap, rsi address, rdx bytes, as the guest set them
    mov eax, RECORD
    mov rcx, 'UMICFG01'
    cmp [rax], rcx
    jne .as_built
    mov rcx, [rax+24]
    test rcx, rcx
    jz .as_built
    mov rsi, [rax+16]
    mov rdx, rcx
.as_built:
    jmp heap_init
    align 64, int3
libs:                           ; rdi the guest's own table, rsi 1
    mov eax, RECORD
    mov rcx, 'UMICFG01'
    cmp [rax], rcx
    jne .as_built
    mov rcx, [rax+32]
    test rcx, rcx
    jz .as_built
    mov r8, [rax+40]
    movups xmm0, [rdi]
    movups [r8], xmm0
    mov rax, [rdi+16]
    mov [r8+16], rax
    mov rdi, r8
    lea rsi, [rcx+1]
.as_built:
    jmp bind_libs
