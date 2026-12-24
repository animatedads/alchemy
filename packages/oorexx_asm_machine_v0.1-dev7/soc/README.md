# Whole chips, one file each

- Architecture: Tom Dyer
- Code: Claude (Opus 5.6)

A `.soc` file is the authority for a system on a chip, as an `.isa` file is for a processor core. The core is separate: several
chips share one (`core: avr8` is `isa/avr8.isa`).

| Line | Meaning |
|---|---|
| `flash:` `ram:` `eeprom:` | sizes; `ram` is first address and size |
| `pcbytes:` `vectorbytes:` | bytes of a return address, bytes for each interrupt vector |
| `PORTS B C D` | the ports the chip has |
| `REG address name reset \| bits` | a register, its value after reset, its bits 7 to 0 |
| `VECTOR number name` | an interrupt, with the name the maker gives it |
| `PART kind number words` | a peripheral and the pins it is on |

Registers, bits and vectors come from Microchip's device files by way of avr-libc, with `tests/witness/make_soc.py`. Parts, pins and
memories are from the data sheets.

A new chip of the family: make the file, add its parts, and name it in `chips`, `realChip` of `src/AsmMachines.cls` and
`avrChip` of `src/AsmElf.cls`. A new family: its core, and its parts as subclasses of `SocPart` (`src/SocDevice.cls`), which knows no
maker. A part says when its next event is and is called then; it does not count clocks one by one.
