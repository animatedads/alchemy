; cc65_start.s - the least that cc65's code needs: its own stack pointer.
; Architecture: Tom Dyer.  Code: Claude (Opus 5.6).
        .import _entry, __STACK__
        .importzp sp
        .segment "STARTUP"
        lda #<__STACK__
        sta sp
        lda #>__STACK__
        sta sp+1
        jmp _entry
