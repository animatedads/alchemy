ENTRY(_start)
SECTIONS {
  . = 0;
  .text : { *(.text) }
  . = 0x10000 - 16;
  .reset : { *(.reset) }
}
