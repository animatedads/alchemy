/* ROM2 layout: page-aligned; file offset = address, so the file is its own memory image except the zero pages at the end */
/* PT_GNU_STACK without X: a library that does not say so asks for an executable stack, and a new glibc refuses to load it */
PHDRS { meta PT_LOAD FILEHDR PHDRS FLAGS(4); text PT_LOAD FLAGS(5); data PT_LOAD FLAGS(6); dyn PT_DYNAMIC FLAGS(4); stack PT_GNU_STACK FLAGS(6); }
SECTIONS {
 . = SIZEOF_HEADERS;
 .hash : { *(.hash) } :meta
 .gnu.hash : { *(.gnu.hash) } :meta
 .dynsym : { *(.dynsym) } :meta
 .dynstr : { *(.dynstr) } :meta
 .rela.dyn : { *(.rela.*) } :meta
 .rodata : { *(.rodata .rodata.*) } :meta
 . = ALIGN(4096);
 .text : { *(.text .text.*) } :text
 . = ALIGN(4096);
 .data : { *(.data.rel.ro .data.rel.ro.* .got .got.plt .data .data.*) } :data
 .dynamic : { *(.dynamic) } :data :dyn
 .bss : { *(.bss .bss.* COMMON) } :data
 /DISCARD/ : { *(.comment) *(.note.*) *(.eh_frame) *(.eh_frame_hdr) }
}
