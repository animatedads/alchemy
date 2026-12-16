PYTHON ?= /usr/bin/python3
PYCONFIG ?= /usr/bin/python3-config
CC ?= cc
.PHONY: all check census clean
all: build/python-umi.elf
build/bootstrap.h: src/bootstrap.py
	mkdir -p build
	$(PYTHON) -c 'from pathlib import Path; b=Path("$<").read_bytes()+b"\0"; print("static const unsigned char bootstrap[]={"+",".join(map(str,b))+"};")' > $@
build/python-umi.elf: src/entry.c build/bootstrap.h
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -Ibuild $$($(PYCONFIG) --includes) src/entry.c $$($(PYCONFIG) --embed --ldflags) -o $@
check: all
	$(PYTHON) tests/check.py build/python-umi.elf
census:
	$(PYTHON) tests/census.py
clean:
	rm -rf build

# Static CPython core, still Linux-hosted; optional SHA2 builtin excluded.
PYLIB ?= /usr/lib/x86_64-linux-gnu/libpython3.13.a
PYBUILTINS ?= /usr/lib/python3.13/config-3.13-x86_64-linux-gnu/config.c
.PHONY: static-core-check native-boot bios3-check
build/config-no-sha2.c: $(PYBUILTINS)
	mkdir -p build
	grep -q '^[[:space:]]*{"_sha2", PyInit__sha2},' "$<"
	sed '/{"_sha2", PyInit__sha2},/d' "$<" > $@
build/config-no-sha2.o: build/config-no-sha2.c
	$(CC) -O2 $$($(PYCONFIG) --includes) -c $< -o $@
build/entry.o: src/entry.c build/bootstrap.h
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -Ibuild $$($(PYCONFIG) --includes) -c $< -o $@
build/python-core-closure.o: build/entry.o build/config-no-sha2.o
	ld -r -o $@ $^ $(PYLIB)
build/python-umi-static-core.elf: build/entry.o build/config-no-sha2.o
	$(CC) -no-pie -rdynamic $^ $(PYLIB) -lm -ldl -lz -lexpat -o $@
static-core-check: build/python-umi-static-core.elf build/python-core-closure.o
	$(PYTHON) tests/check.py build/python-umi-static-core.elf
	nm -u build/python-core-closure.o > build/core-undefined.txt
build/boot.o: native/boot.S
	mkdir -p build
	$(CC) -c -m64 -ffreestanding -fno-pie $< -o $@
build/guest.o: native/guest.c
	mkdir -p build
	$(CC) -c -m64 -O2 -ffreestanding -fno-pie -fno-stack-protector -mno-red-zone -mgeneral-regs-only -Wall -Wextra -Werror $< -o $@
build/guest.elf: build/boot.o build/guest.o native/link.ld
	ld -T native/link.ld -o $@ build/boot.o build/guest.o
build/guest.bin: build/guest.elf
	objcopy -O binary $< $@
native-boot: build/guest.bin
	@test -z "$$(nm -u build/guest.elf)"
bios3-check: native-boot
	$(PYTHON) tests/bios3_check.py "$(QEMU)" "$(BIOS)" build/guest.bin --accel "$(or $(ACCEL),tcg)"

.PHONY: reduced-check
build/config-reduced.c: tests/reduced_profile.py $(PYBUILTINS)
	mkdir -p build
	$(PYTHON) $< "$(PYBUILTINS)" $@
build/config-reduced.o: build/config-reduced.c
	$(CC) -O2 $$($(PYCONFIG) --includes) -c $< -o $@
build/python-reduced-closure.o: build/entry.o build/config-reduced.o
	ld -r -o $@ $^ $(PYLIB)
build/python-umi-reduced.elf: build/entry.o build/config-reduced.o
	$(CC) -no-pie -rdynamic $^ $(PYLIB) -lm -ldl -lz -o $@
reduced-check: build/python-umi-reduced.elf build/python-reduced-closure.o
	$(PYTHON) tests/check.py build/python-umi-reduced.elf
	nm -u build/python-reduced-closure.o > build/reduced-undefined.txt

# Matching stdlib bytecode, not a source port of CPython. No runtime stdlib path.
PY_STDLIB ?= /usr/lib/python3.13
.PHONY: frozen-check
build/frozen.h: tests/freeze_stdlib.py
	mkdir -p build
	$(PYTHON) $< $(PY_STDLIB) $@ build/frozen-manifest.tsv
build/config-frozen.c: tests/frozen_profile.py $(PYBUILTINS)
	mkdir -p build
	$(PYTHON) $< "$(PYBUILTINS)" $@
build/config-frozen.o: build/config-frozen.c
	$(CC) -O2 $$($(PYCONFIG) --includes) -c $< -o $@
build/frozen-entry.o: src/frozen_entry.c build/bootstrap.h build/frozen.h
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -Ibuild $$($(PYCONFIG) --includes) -c $< -o $@
build/python-frozen-closure.o: build/frozen-entry.o build/config-frozen.o
	ld -r -o $@ $^ $(PYLIB)
build/python-umi-frozen.elf: build/frozen-entry.o build/config-frozen.o
	$(CC) -no-pie -rdynamic $^ $(PYLIB) -lm -ldl -lz -lexpat -o $@
frozen-check: build/python-umi-frozen.elf build/python-frozen-closure.o
	$(PYTHON) tests/frozen_check.py build/python-umi-frozen.elf
	nm -u build/python-frozen-closure.o > build/frozen-undefined.txt
build/arena.o: native/arena.c native/arena.h
	$(CC) -std=c11 -O2 -ffreestanding -fno-builtin -Wall -Wextra -Werror -c $< -o $@
build/arena-entry.o: src/arena_entry.c build/bootstrap.h build/frozen.h native/arena.h
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -Ibuild -Inative $$($(PYCONFIG) --includes) -c $< -o $@
build/python-umi-arena.elf: build/arena-entry.o build/arena.o build/config-frozen.o
	$(CC) -no-pie -rdynamic $^ $(PYLIB) -lm -ldl -lz -lexpat -o $@
.PHONY: arena-check
arena-check: build/python-umi-arena.elf
	$(PYTHON) tests/frozen_check.py build/python-umi-arena.elf
.PHONY: arena-probe
arena-probe:
	mkdir -p build
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -Inative -fsanitize=address,undefined -fno-omit-frame-pointer native/arena.c tests/arena_probe.c -o build/arena-probe
	./build/arena-probe

# Dev4 genuine Expat native BIOS witness, separately from CPython.
EXPAT_A ?= /usr/lib/x86_64-linux-gnu/libexpat.a
NATIVE_CFLAGS = -std=c11 -O2 -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -mno-red-zone -Wall -Wextra -Werror
build/expat-runtime.o: native/expat_runtime.c native/arena.h
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
build/expat-guest.o: native/expat_guest.c
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
build/expat-guest.elf: build/boot.o build/expat-guest.o build/expat-runtime.o build/arena.o native/link.ld $(EXPAT_A)
	ld -T native/link.ld -o $@ $(filter %.o,$^) $(EXPAT_A)
	@test -z "$$(nm -u $@)"
build/expat-guest.bin: build/expat-guest.elf
	objcopy -O binary $< $@
.PHONY: expat-native
expat-native: build/expat-guest.bin

# Same genuine archive used by hosted CPython; no dynamic libexpat dependency.
build/python-umi-expat-static.elf: build/arena-entry.o build/arena.o build/config-frozen.o $(EXPAT_A)
	$(CC) -no-pie -rdynamic $(filter %.o,$^) $(PYLIB) $(EXPAT_A) -lm -ldl -lz -o $@
.PHONY: expat-python-check
expat-python-check: build/python-umi-expat-static.elf
	$(PYTHON) tests/frozen_check.py build/python-umi-expat-static.elf

# External fixed-base prepared ROM2 candidate; not general ELF loader or ROM1.
ROM_CFLAGS = $(filter-out -fno-pie,$(NATIVE_CFLAGS)) -fpie
build/expat-rom-library.o: native/expat_library.c native/expat_library.h
	mkdir -p build
	$(CC) $(ROM_CFLAGS) -c $< -o $@
build/expat-rom-runtime.o: native/expat_runtime.c native/arena.h
	mkdir -p build
	$(CC) $(ROM_CFLAGS) -c $< -o $@
build/expat-rom-arena.o: native/arena.c native/arena.h
	mkdir -p build
	$(CC) $(ROM_CFLAGS) -c $< -o $@
build/expat-rom.elf: build/expat-rom-library.o build/expat-rom-runtime.o build/expat-rom-arena.o native/expat_rom.ld $(EXPAT_A)
	ld --no-relax -T native/expat_rom.ld -o $@ $(filter %.o,$^) $(EXPAT_A)
	@test -z "$$(nm -u $@)"
build/expat-rom.bin: build/expat-rom.elf
	objcopy -O binary --only-section=.text --only-section=.rodata $< $@
	truncate -s 4M $@
build/expat-private.bin: build/expat-rom.elf
	objcopy -O binary --only-section=.data $< $@
	truncate -s 8M $@
build/expat-rom-boot.o: native/boot.S
	mkdir -p build
	$(CC) -DEXTERNAL_EXPAT -c -m64 -ffreestanding -fno-pie $< -o $@
build/expat-rom-guest.o: native/expat_rom_guest.c native/expat_library.h
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -mgeneral-regs-only -c $< -o $@
build/expat-rom-guest.elf: build/expat-rom-boot.o build/expat-rom-guest.o native/link.ld
	ld -T native/link.ld -o $@ $(filter %.o,$^)
	@test -z "$$(nm -u $@)"
build/expat-rom-guest.bin: build/expat-rom-guest.elf
	objcopy -O binary $< $@
.PHONY: expat-rom
expat-rom: build/expat-rom.bin build/expat-private.bin build/expat-rom-guest.bin

# Dev5 portable text closure and same-object native diagnostic.
.PHONY: text-check text-native text-python-check text-closure
build/portable-text.o: native/portable_text.c
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
	@test -z "$$(nm -u $@)"
build/portable-text-probe.o: build/portable-text.o
	objcopy --prefix-symbols=umi_ $< $@
build/text-probe: tests/text_probe.c build/portable-text-probe.o
	$(CC) -O2 -Wall -Wextra -Werror -Wno-stringop-truncation -no-pie $^ -o $@
text-check: build/text-probe
	ulimit -c 0; ./build/text-probe
build/text-guest.o: native/text_guest.c
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -mgeneral-regs-only -c $< -o $@
build/text-selftest.o: native/text_selftest.c
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
build/text-guest.elf: build/boot.o build/text-guest.o build/text-selftest.o build/portable-text.o native/link.ld
	ld -T native/link.ld -o $@ $(filter %.o,$^)
	@test -z "$$(nm -u $@)"
build/text-guest.bin: build/text-guest.elf
	objcopy -O binary $< $@
text-native: build/text-guest.bin
build/python-umi-text.elf: build/arena-entry.o build/arena.o build/config-frozen.o build/portable-text.o $(EXPAT_A)
	$(CC) -no-pie -rdynamic $(filter %.o,$^) $(PYLIB) $(EXPAT_A) -lm -ldl -lz -o $@
text-python-check: build/python-umi-text.elf
	LC_ALL=C $(PYTHON) tests/frozen_check.py build/python-umi-text.elf
build/text-before.o: build/arena-entry.o build/arena.o build/config-frozen.o $(EXPAT_A)
	ld -r -o $@ $(filter %.o,$^) $(PYLIB) $(EXPAT_A)
build/text-after.o: build/text-before.o build/portable-text.o
	ld -r -o $@ $^
text-closure: build/text-after.o
	nm -u build/text-before.o > build/text-before.txt
	nm -u build/text-after.o > build/text-after.txt
	wc -l build/text-before.txt build/text-after.txt

# Dev6 standalone LP64 numeric witness; deliberately not linked into hosted
# CPython (guest errno is single-context and must not replace host TLS).
.PHONY: numeric-check numeric-native numeric-bios-check
build/portable-numeric.o: native/portable_numeric.c
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
	@test -z "$$(nm -u $@)"
build/portable-numeric-probe.o: build/portable-numeric.o
	objcopy --prefix-symbols=umi_ $< $@
build/numeric-probe: tests/numeric_probe.c build/portable-numeric-probe.o
	$(CC) -std=c11 -O2 -fno-builtin -Wall -Wextra -Werror -no-pie $^ -lm -o $@
numeric-check: build/numeric-probe
	LC_ALL=C ./build/numeric-probe
build/numeric-selftest.o: native/numeric_selftest.c
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
build/numeric-guest.o: native/text_guest.c
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -mgeneral-regs-only -Dtext_selftest=numeric_selftest -c $< -o $@
build/numeric-guest.elf: build/boot.o build/numeric-guest.o build/numeric-selftest.o build/portable-numeric.o native/link.ld
	ld -T native/link.ld -o $@ $(filter %.o,$^)
	@test -z "$$(nm -u $@)"
build/numeric-guest.bin: build/numeric-guest.elf
	objcopy -O binary $< $@
numeric-native: build/numeric-guest.bin
numeric-bios-check: numeric-native
	$(PYTHON) tests/text_bios_check.py "$(QEMU)" "$(BIOS)" build/numeric-guest.bin --accel "$(or $(ACCEL),tcg)"

.PHONY: ctype-check
build/portable-ctype.o: native/portable_ctype.c native/portable_ctype_tables.h
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
	@test -z "$$(nm -u $@)"
build/portable-ctype-probe.o: build/portable-ctype.o
	objcopy --prefix-symbols=umi_ $< $@
build/ctype-probe: tests/ctype_probe.c build/portable-ctype-probe.o
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -no-pie $^ -o $@
ctype-check: build/ctype-probe
	$(PYTHON) tests/generate_ctype.py build/ctype-rebuilt.h
	cmp build/ctype-rebuilt.h native/portable_ctype_tables.h
	LC_ALL=C ./build/ctype-probe

ESTATE_DEV37 = estate/dev37
ESTATE_CXXFLAGS = -std=c++17 -O2 -ffreestanding -fno-builtin -fno-pie -fno-stack-protector -fno-exceptions -fno-rtti -mno-red-zone -Wall -Wextra -Werror -I$(ESTATE_DEV37)
build/native-estate-stdio.o: $(ESTATE_DEV37)/NativeStdio.cpp $(ESTATE_DEV37)/NativeStdio.hpp
	mkdir -p build
	$(CXX) $(ESTATE_CXXFLAGS) -c $< -o $@
build/native-estate-process.o: $(ESTATE_DEV37)/NativeProcess.cpp $(ESTATE_DEV37)/NativeProcess.hpp
	mkdir -p build
	$(CXX) $(ESTATE_CXXFLAGS) -c $< -o $@
build/estate-selftest.o: native/estate_selftest.cpp $(ESTATE_DEV37)/NativeProcess.hpp $(ESTATE_DEV37)/NativeStdio.hpp
	mkdir -p build
	$(CXX) $(ESTATE_CXXFLAGS) -c $< -o $@
build/numeric-guest.elf: build/portable-ctype.o build/portable-text.o build/native-estate-stdio.o build/native-estate-process.o build/estate-selftest.o

# Dev7: stable CPython Limited API adapter. The hosted witness links the
# actual installed 3.13 shared library, not a native guest interpreter.
# Pass CPY_LIMITED_INCLUDE explicitly; 3.12+ Limited API headers supported.
CPY_LIMITED_INCLUDE ?= /opt/codex/runtimes/codex-primary-runtime/dependencies/python/include/python3.12
CPY_HOST_SHARED ?= /usr/lib/x86_64-linux-gnu/libpython3.13.so.1.0
.PHONY: bank-adapter-check bank-adapter-object
build/python-bank-host.so: native/python_bank.c native/python_bank.h
	mkdir -p build
	@test -f "$(CPY_LIMITED_INCLUDE)/Python.h" && test -f "$(CPY_HOST_SHARED)"
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -fPIC -shared -I"$(CPY_LIMITED_INCLUDE)" $< "$(CPY_HOST_SHARED)" -Wl,-z,defs -o $@
build/python-bank.o: native/python_bank.c native/python_bank.h
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -I"$(CPY_LIMITED_INCLUDE)" -c $< -o $@
bank-adapter-object: build/python-bank.o
	nm -u $<
bank-adapter-check: build/python-bank-host.so bank-adapter-object
	$(PYTHON) -I -S tests/bank_adapter_check.py build/python-bank-host.so

.PHONY: python-native-entry-object
build/python-native-entry.o: native/python_guest.c native/python_bank.h
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -mgeneral-regs-only -c $< -o $@
python-native-entry-object: build/python-native-entry.o bank-adapter-object
	nm -u build/python-native-entry.o

# Dev8 exact upstream 3.13.5 configuration-layout hosted witness; target
# startup source uses the actual source-built Python.h instead of this shim.
CPY_3135_HEADERS = third_party/cpython-3.13.5
.PHONY: startup-host-check startup-native-object
build/startup-frozen.h: tests/freeze_stdlib.py $(CPY_3135_HEADERS)/Lib/xml/etree/ElementPath.py
	mkdir -p build
	$(PYTHON) tests/freeze_stdlib.py "$(PY_STDLIB)" $@ build/startup-frozen-manifest.tsv "$(CPY_3135_HEADERS)/Lib"
	cmp build/startup-frozen-manifest.tsv evidence/dev3/frozen-manifest.tsv
build/python-startup-host.o: native/python_startup.c native/python_startup.h native/host_3135_abi.h build/bootstrap.h build/startup-frozen.h
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -DPYUMI_HOST_EXACT_ABI_WITNESS -I$(CPY_3135_HEADERS) -Ibuild -Inative -c $< -o $@
build/python-bank-host.o: native/python_bank.c native/python_bank.h
	mkdir -p build
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -I"$(CPY_LIMITED_INCLUDE)" -c $< -o $@
build/startup-host: tests/startup_host.c build/python-startup-host.o build/python-bank-host.o build/arena.o
	$(CC) -std=c11 -O2 -Wall -Wextra -Werror -Inative $^ "$(CPY_HOST_SHARED)" -o $@
startup-host-check: build/startup-host
	$(PYTHON) -I -S tests/startup_host_check.py build/startup-host "$(CPY_HOST_SHARED)"
# Never compile this target using a partial/host ABI shim. Supply an actual
# configured source tree and generated pyconfig.h for the native platform.
startup-native-object: build/bootstrap.h build/startup-frozen.h
	@test -n "$(CPY_NATIVE_INCLUDE)" && test -n "$(CPY_NATIVE_CONFIG)" || { echo 'Provide configured native CPython 3.13.5 Include and pyconfig.h directory'; exit 2; }
	@test -f "$(CPY_NATIVE_CONFIG)/pyconfig.h" && test -f "$(CPY_NATIVE_INCLUDE)/Python.h" || { echo "Native configured headers missing"; exit 2; }
	$(CC) $(NATIVE_CFLAGS) -I"$(CPY_NATIVE_CONFIG)" -I"$(CPY_NATIVE_INCLUDE)" -Ibuild -Inative -c native/python_startup.c -o build/python-startup-native.o
	nm -u build/python-startup-native.o

# Symbol inventory only, using exact upstream 3.13.5 HOST layout declarations
# with freestanding compiler flags. Never use as a bootable native core.
.PHONY: lifecycle-layout-witness
build/startup-layout-witness.o: native/python_startup.c native/python_startup.h native/host_3135_abi.h build/bootstrap.h build/startup-frozen.h
	$(CC) $(NATIVE_CFLAGS) -DPYUMI_HOST_EXACT_ABI_WITNESS -I$(CPY_3135_HEADERS) -Ibuild -Inative -c $< -o $@
build/lifecycle-layout-witness.o: build/startup-layout-witness.o build/python-native-entry.o build/python-bank.o build/arena.o
	ld -r -o $@ $^
lifecycle-layout-witness: build/lifecycle-layout-witness.o
	nm -u $<

# Dev9 source-built core and native ABI gate. Explicit supplied archive only.
.PHONY: source-core-check tls-memory-bios-check
source-core-check:
	@test -n "$(CPY_SOURCE_ARCHIVE)" && test -n "$(CPY_SOURCE_WORKDIR)" || { echo 'Set CPY_SOURCE_ARCHIVE and fresh CPY_SOURCE_WORKDIR'; exit 2; }
	PYTHON="$(PYTHON)" port/build-source.sh "$(CPY_SOURCE_ARCHIVE)" "$(CPY_SOURCE_WORKDIR)"
build/boot-tls.o: native/boot.S
	mkdir -p build
	$(CC) -DPYUMI_NATIVE_TLS -c -m64 -ffreestanding -fno-pie $< -o $@
build/memory-abi.o: native/memory_abi.c native/memory_abi.h
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -c $< -o $@
build/tls-memory-selftest.o: native/tls_memory_selftest.c native/memory_abi.h
	mkdir -p build
	$(CC) $(NATIVE_CFLAGS) -ftls-model=local-exec -c $< -o $@
build/tls-memory-guest.elf: build/boot-tls.o build/text-guest.o build/tls-memory-selftest.o build/memory-abi.o build/arena.o build/portable-numeric.o native/python_link.ld
	ld -T native/python_link.ld -o $@ $(filter %.o,$^)
	@test -z "$$(nm -u $@)"
build/tls-memory-guest.bin: build/tls-memory-guest.elf
	objcopy -O binary $< $@
tls-memory-bios-check: build/tls-memory-guest.bin
	$(PYTHON) tests/text_bios_check.py "$(QEMU)" "$(BIOS)" $< --accel "$(or $(ACCEL),tcg)"

# dev10: actual CPython with a fully native final link and BIOS3 TCG test.
.PHONY: native-python-link native-python-bios-check
native-python-link:
	@test -n "$(CPY_SOURCE_WORKDIR)"
	port/link-dev10.sh "$(CPY_SOURCE_WORKDIR)"
native-python-bios-check: native-python-link
	python3 tests/python_bios3_check.py "$(QEMU)" "$(BIOS)" build/dev10/python-guest.bin
	python3 tests/python_bios3_check.py "$(QEMU)" "$(BIOS)" build/dev10/python-guest.bin --negative
	python3 tests/python_bios3_check.py "$(QEMU)" "$(BIOS)" build/dev10/python-guest.bin --no-entropy --cpu qemu64
