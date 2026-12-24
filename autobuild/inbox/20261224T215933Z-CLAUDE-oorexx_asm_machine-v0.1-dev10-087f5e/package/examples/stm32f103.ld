/* stm32f103.ld - where a program lies on an STM32F103CB.   Architecture: Tom Dyer.  Code: Claude (Opus 5.6). */
MEMORY { FLASH (rx) : ORIGIN = 0x08000000, LENGTH = 128K   RAM (rw) : ORIGIN = 0x20000000, LENGTH = 20K }
ENTRY(Reset_Handler)
SECTIONS {
  .text : { KEEP(*(.vectors)) *(.text*) *(.rodata*) . = ALIGN(4); } > FLASH
  .ARM.exidx : { *(.ARM.exidx*) } > FLASH
  _data_start = LOADADDR(.data);
  .data : { . = ALIGN(4); _data = .; *(.data*) . = ALIGN(4); _edata = .; } > RAM AT > FLASH
  .bss (NOLOAD) : { . = ALIGN(4); _bss = .; *(.bss*) *(COMMON) . = ALIGN(4); _ebss = .; end = .; } > RAM
  _stack = ORIGIN(RAM) + LENGTH(RAM);
}
