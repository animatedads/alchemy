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

Chips with registers of 32 bits (`width: 4`) have fields instead of bits, and a few lines more:

| Line | Meaning |
|---|---|
| `flashbase:` | where the flash lies; a program linked there is for this chip |
| `hertz:` | the crystal on the board |
| `pins: PA0-15 PC13-15` | the pins the package has |
| `REG address name reset 4 \| FIELD:lowest:bits` | a register and its fields |
| `AF function PIN:FIELD=VALUE ...` | the pins a function can come out on, and what the remapping register says then |
| `PART i2c N` `PART can 1` | the buses; the other end is given from outside |
| `signature: address bytes` | what the maker wrote into the chip |

The STM32F103's registers and fields come from ST's header (cmsis-device-f1, Apache 2.0) with `tests/witness/make_soc_st.py`. What ARM puts
around every Cortex-M3 is in `src/CortexParts.cls`, what ST puts there in `src/Stm32Parts.cls`. Another STM32F1 is a `.soc` file.

The ATmegas' registers, bits and vectors come from Microchip's device files by way of avr-libc, with `tests/witness/make_soc.py`. Parts, pins and
memories are from the data sheets.

A new chip of the family: make the file, add its parts, and name it in `chips`, `realChip` of `src/AsmMachines.cls` and
`avrChip` of `src/AsmElf.cls`. A new family: its core, and its parts as subclasses of `SocPart` (`src/SocDevice.cls`), which knows no
maker. A part says when its next event is and is called then; it does not count clocks one by one.
