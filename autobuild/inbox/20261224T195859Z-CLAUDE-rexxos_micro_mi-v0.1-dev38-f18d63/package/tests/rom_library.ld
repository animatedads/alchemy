PHDRS { meta PT_LOAD FILEHDR PHDRS FLAGS(4); text PT_LOAD FLAGS(5); dyn PT_DYNAMIC FLAGS(4); }
SECTIONS {
 . = SIZEOF_HEADERS;
 .hash : { *(.hash) } :meta
 .gnu.hash : { *(.gnu.hash) } :meta
 .dynsym : { *(.dynsym) } :meta
 .dynstr : { *(.dynstr) } :meta
 .dynamic (READONLY) : { *(.dynamic) } :meta :dyn
 .rodata : { *(.rodata .rodata.*) } :meta
 . = ALIGN(4096);
 .text : { *(.text .text.*) } :text
 /DISCARD/ : { *(.comment) *(.note.GNU-stack) }
}
