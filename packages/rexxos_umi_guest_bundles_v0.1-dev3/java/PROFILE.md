# Java uMI profile target: Java ME Embedded scope, bare-metal x86_64
Architecture: Tom Dyer. Written by Muse (Muse Spark 1.3).

Oracle Java ME Embedded reached x86 only as OS-hosted Linux/x86
builds/previews and Windows/x86 SDK emulation; production ports
were ARM with an OS/RTOS adaptation layer and closed binaries.
This guest is the opposite shape: freestanding x86_64, no OS, no
libc, boots in the qemu-umi slot under BIOS 3, classes arrive in
DOWN slots. Scope target is therefore the ME *API profile*, not
the Oracle distribution.

## In scope (CLDC/MEEP-shaped core)
- java.lang: Object, String, StringBuffer/Builder, Math, wrappers,
  Character, System (properties report CLDC-1.1 / MEEP-8.0 /
  qemu-umi), Runtime, Thread/Runnable, Throwable hierarchy,
  synchronized monitors
- java.util: Vector, Hashtable, HashMap, ArrayList, Deque,
  Iterator/Enumeration, Calendar/GregorianCalendar, Date, Random
- java.io: PrintStream/Writer, ByteArray in/out, Data in/out
  (writeInt/readInt/writeUTF/readUTF...), stream read/write/close
- java.time: LocalDateTime/LocalDate/LocalTime basics
- javax.microedition.midlet.MIDlet lifecycle stubs
- Job-brought runtime classes (e.g. all 42 NetRexxR.jar classes)
  executing as ordinary bytecode

## Out of scope
- AWT/Swing/LCDUI graphics, MMAPI media, PIM, Bluetooth, etc.
- File system, sockets, processes: a uMI is networkless; I/O is
  the DOWN/UP banks and serial. Connector-style APIs would map to
  bank slots, not host devices.
- Reflection beyond getName/forName identity, invokedynamic,
  lambdas, stack traces (pending), JNI.

## Measured (2026-12-15, TCG)
Guest ELF ~60KB (dev1 was 11,244 B; growth is the java core +
NetRexx-capable limits), 8MiB arena, 40MiB guest RAM template
shared copy-on-write across the pool. ME test job (Random seeded,
Vector, Hashtable, Data streams round-trip, getProperty) result
12980 PASS 8/8; Thread/synchronized 2000 PASS 8/8; real NetRexx
testdate PASS 8/8. KVM/PSS unconfirmed on this host.
