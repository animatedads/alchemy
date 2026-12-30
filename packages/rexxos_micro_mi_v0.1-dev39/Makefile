CXX ?= g++
LD = ld
OBJCOPY = objcopy
FLAGS = -m64 -O2 -ffreestanding -fno-builtin -fno-exceptions -fno-rtti -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -mgeneral-regs-only -Wall -Wextra -Werror
C_ALIASES = $(foreach sym,malloc calloc realloc free strlen strcmp strncmp memchr strchr strcpy strncpy strncat strrchr strstr strdup,-D$(sym)=umi_$(sym))
.PHONY: all check boot clean host-test
all: build/umi.elf
build:
	mkdir -p build
build/boot.o: src/boot.S | build
	$(CXX) -m64 -c $< -o $@
build/%.o: src/%.cpp src/heap.h src/image.h src/activity.h src/clock.h port/Platform.hpp port/MemoryPort.hpp | build
	$(CXX) $(FLAGS) -Isrc -Iport -c $< -o $@
build/fp_selftest.o: src/fp_selftest.cpp src/activity.h | build
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx -Isrc -c $< -o $@
build/pack: tests/pack.cpp src/image.cpp src/image.h | build
	$(CXX) -std=c++17 -O2 -Wall -Wextra -Werror -Isrc tests/pack.cpp src/image.cpp -o $@
build/boot.umi: build/pack image/boot.rex
	./build/pack image/boot.rex $@
build/image_blob.o: src/image.S build/boot.umi
	$(CXX) -m64 -c $< -o $@
build/switch.o: src/switch.S | build
	$(CXX) -m64 -c $< -o $@
build/platform.o: port/Platform.cpp port/Platform.hpp port/SysThread.hpp port/SysSemaphore.hpp src/activity.h | build
	$(CXX) $(FLAGS) -Isrc -Iport -c $< -o $@
build/platform-selftest.o: port/selftest.cpp port/Platform.hpp port/SysThread.hpp port/SysSemaphore.hpp src/activity.h | build
	$(CXX) $(FLAGS) -Isrc -Iport -c $< -o $@
build/sysactivity.o: port/SysActivityNative.cpp port/SysActivity.hpp port/Platform.hpp | build
	$(CXX) $(FLAGS) -Isrc -Iport -c $< -o $@
build/activity-selftest.o: port/activity_selftest.cpp port/SysActivity.hpp port/Platform.hpp | build
	$(CXX) $(FLAGS) -Isrc -Iport -c $< -o $@
build/memory-port.o: port/MemoryPort.cpp port/MemoryPort.hpp src/heap.h | build
	$(CXX) $(FLAGS) -Isrc -Iport -c $< -o $@
IMAGE_PORT_OBJS = build/saved-image.o build/saved-image-selftest.o
build/saved-image.o: port/SavedImage.cpp port/SavedImage.hpp | build
	$(CXX) $(FLAGS) -Iport -c $< -o $@
build/saved-image-selftest.o: port/saved_image_selftest.cpp port/SavedImage.hpp | build
	$(CXX) $(FLAGS) -Iport -c $< -o $@
MAILBOX_OBJS = $(IMAGE_PORT_OBJS) build/mail-envelope.o build/mail-guest.o build/mail-selftest.o
build/mail-envelope.o: mailbox/envelope.cpp mailbox/envelope.hpp | build
	$(CXX) $(FLAGS) -Imailbox -c $< -o $@
build/mail-guest.o: mailbox/guest.cpp mailbox/guest.hpp mailbox/envelope.hpp mailbox/run_slot.hpp | build
	$(CXX) $(FLAGS) -Imailbox -c $< -o $@
build/mail-selftest.o: mailbox/guest_selftest.cpp mailbox/guest.hpp | build
	$(CXX) $(FLAGS) -Imailbox -c $< -o $@
build/umi64.elf: build/boot.o build/kernel.o build/heap.o build/cxx_heap.o build/memory-port.o build/c_runtime.o build/c_runtime_selftest.o build/runtime.o build/image.o build/image_blob.o build/activity.o build/fp_selftest.o build/cxx_guard.o build/guard_selftest.o build/clock.o build/switch.o build/platform.o build/platform-selftest.o build/sysactivity.o build/activity-selftest.o $(MAILBOX_OBJS) src/link.ld
	$(LD) -m elf_x86_64 -T src/link.ld -o $@ build/boot.o build/kernel.o build/heap.o build/cxx_heap.o build/memory-port.o build/c_runtime.o build/c_runtime_selftest.o build/runtime.o build/image.o build/image_blob.o build/activity.o build/fp_selftest.o build/cxx_guard.o build/guard_selftest.o build/clock.o build/switch.o build/platform.o build/platform-selftest.o build/sysactivity.o build/activity-selftest.o $(MAILBOX_OBJS)
build/umi.elf: build/umi64.elf
	$(OBJCOPY) -O elf32-i386 $< $@
host-test: build/boot.umi | build
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Isrc tests/heap_test.cpp src/heap.cpp -o build/heap-test
	./build/heap-test
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -fno-builtin -Dmemcpy=umi_memcpy -Dmemset=umi_memset -Dmemmove=umi_memmove -Dmemcmp=umi_memcmp -c src/runtime.cpp -o build/runtime-host.o
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie tests/runtime_test.cpp build/runtime-host.o -o build/runtime-test
	./build/runtime-test
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Isrc tests/image_test.cpp src/image.cpp -o build/image-test
	./build/image-test build/boot.umi image/boot.rex
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -no-pie -Isrc tests/activity_test.cpp src/activity.cpp src/switch.S -pthread -o build/activity-test
	./build/activity-test
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -msse2 -mno-avx -no-pie -Isrc tests/fp_test.cpp src/fp_selftest.cpp src/activity.cpp src/switch.S -pthread -o build/fp-test
	./build/fp-test
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -fno-exceptions -Isrc -c src/cxx_guard.cpp -o build/guard-abi-host.o
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -fno-exceptions -Isrc -c src/guard_selftest.cpp -o build/guard-selftest-host.o
	$(OBJCOPY) --redefine-sym __cxa_guard_acquire=umi_guard_acquire --redefine-sym __cxa_guard_release=umi_guard_release --redefine-sym __cxa_guard_abort=umi_guard_abort build/guard-abi-host.o
	$(OBJCOPY) --redefine-sym __cxa_guard_acquire=umi_guard_acquire --redefine-sym __cxa_guard_release=umi_guard_release --redefine-sym __cxa_guard_abort=umi_guard_abort build/guard-selftest-host.o
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -no-pie -Isrc tests/guard_test.cpp src/activity.cpp src/switch.S build/guard-abi-host.o build/guard-selftest-host.o -pthread -o build/guard-test
	./build/guard-test
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -no-pie -Isrc tests/timing_test.cpp src/activity.cpp src/switch.S -pthread -o build/timing-test
	./build/timing-test
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -no-pie -Isrc -Iport tests/platform_test.cpp port/Platform.cpp port/selftest.cpp port/SysActivityNative.cpp port/activity_selftest.cpp src/activity.cpp src/switch.S -pthread -o build/platform-test
	./build/platform-test
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Isrc -Iport tests/memory_port_test.cpp port/MemoryPort.cpp src/heap.cpp -o build/memory-port-test
	./build/memory-port-test
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -fno-builtin -Isrc -Iport $(C_ALIASES) -c src/c_runtime.cpp -o build/c-abi-host.o
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -fno-builtin -Isrc -Iport $(C_ALIASES) -c src/c_runtime_selftest.cpp -o build/c-abi-selftest-host.o
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Isrc -Iport tests/c_runtime_test.cpp src/heap.cpp port/MemoryPort.cpp build/c-abi-host.o build/c-abi-selftest-host.o -o build/c-abi-test
	./build/c-abi-test
mailbox-check: | build
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Imailbox tests/guest_mailbox_test.cpp mailbox/guest.cpp mailbox/envelope.cpp mailbox/guest_selftest.cpp -o build/mailbox-test
	./build/mailbox-test
.PHONY: mailbox-check
saved-image-check: | build
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Iport tests/saved_image_test.cpp port/SavedImage.cpp port/saved_image_selftest.cpp -o build/saved-image-test
	./build/saved-image-test
.PHONY: saved-image-check
check: all host-test mailbox-check saved-image-check
	sh tests/check.sh
boot: check
	sh tests/boot.sh
clean:
	rm -rf build

# Separate, experimental static exception image. Normal all/check/boot remain
# bootstrap targets; the runtime archives are the local compiler's inputs.
EH_FLAGS = $(filter-out -fno-exceptions -fno-rtti -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx
EH_LIBS = --start-group $(shell $(CXX) -print-file-name=libstdc++.a) $(shell $(CXX) -print-file-name=libsupc++.a) $(shell $(CXX) -print-file-name=libgcc_eh.a) $(shell $(CXX) -print-libgcc-file-name) --end-group
STL_OBJS = build/stl-runtime.o build/stl-selftest.o build/utf8proc.o
EH_BASE = build/heap.o build/eh-cxx-heap.o build/memory-port.o build/c_runtime.o build/runtime.o build/activity.o build/switch.o build/cxx_guard.o
EH_GUEST = build/boot.o build/eh-kernel.o $(EH_BASE) build/c_runtime_selftest.o build/image.o build/image_blob.o build/fp_selftest.o build/guard_selftest.o build/clock.o build/platform.o build/platform-selftest.o build/sysactivity.o build/activity-selftest.o $(MAILBOX_OBJS)
.PHONY: eh-check eh-boot
build/eh-runtime.o: src/eh_runtime.cpp src/activity.h | build
	$(CXX) $(EH_FLAGS) -Isrc -Iport -c $< -o $@
build/eh-selftest.o: src/eh_selftest.cpp src/activity.h src/heap.h | build
	$(CXX) $(EH_FLAGS) -Isrc -Iport -c $< -o $@
build/eh-kernel.o: src/kernel.cpp src/activity.h | build
	$(CXX) $(FLAGS) -DUMI_EXPERIMENTAL_EH -Isrc -Iport -c $< -o $@
build/eh-host-start.o: tests/eh_host.S | build
	$(CXX) -m64 -c $< -o $@
build/eh-host-main.o: tests/eh_host.cpp src/activity.h src/heap.h | build
	$(CXX) $(EH_FLAGS) -Isrc -Iport -c $< -o $@
build/eh-host.elf: build/eh-host-start.o build/eh-host-main.o $(EH_BASE) build/eh-runtime.o build/eh-selftest.o $(STL_OBJS) $(MAILBOX_OBJS) tests/eh_host.ld
	$(LD) -m elf_x86_64 --gc-sections --eh-frame-hdr -T tests/eh_host.ld -o $@ $(filter %.o,$^) $(EH_LIBS)
build/umi-eh64.elf: $(EH_GUEST) build/eh-runtime.o build/eh-selftest.o $(STL_OBJS) src/eh_link.ld
	$(LD) -m elf_x86_64 --gc-sections --eh-frame-hdr -T src/eh_link.ld -o $@ $(filter %.o,$^) $(EH_LIBS)
build/umi-eh.elf: build/umi-eh64.elf
	$(OBJCOPY) -O elf32-i386 $< $@
eh-check: build/eh-host.elf build/umi-eh.elf
	sh tests/eh_check.sh
eh-boot: check eh-check
	UMI_BOOT_LOG=build/eh-boot.log UMI_BOOT_ELF=build/umi-eh.elf UMI_EXPECT_EH=1 sh tests/boot.sh

build/eh-cxx-heap.o: src/cxx_heap.cpp src/heap.h port/MemoryPort.hpp | build
	$(CXX) $(EH_FLAGS) -DUMI_THROWING_NEW -ffunction-sections -fdata-sections -Isrc -Iport -c $< -o $@
build/stl-runtime.o: src/stl_runtime.cpp | build
	$(CXX) $(EH_FLAGS) -ffunction-sections -fdata-sections -c $< -o $@
build/stl-selftest.o: src/stl_selftest.cpp vendor/utf8proc/utf8proc.h | build
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) -ffunction-sections -fdata-sections -Isrc -Ivendor/utf8proc -c $< -o $@
build/utf8proc.o: vendor/utf8proc/utf8proc.c vendor/utf8proc/utf8proc.h vendor/utf8proc/utf8proc_data.c | build
	$(CC) -std=c99 -m64 -O2 -ffreestanding -fno-builtin -fno-stack-protector -fno-pic -fno-pie -mno-red-zone -msse2 -mno-avx -ffunction-sections -fdata-sections -c $< -o $@

# Explicit dependency on the verified upstream SysFile declaration, not a duplicate ABI.
UPSTREAM ?=
RESOURCE_INCLUDES = -Iport -I$(UPSTREAM)/common/platform/unix -I$(UPSTREAM)/api/platform/unix
.PHONY: native-file-check
native-file-check: | build
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to the pinned r13938 tree'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-file-source.txt
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(RESOURCE_INCLUDES) port/SysFileNative.cpp tests/native_file_test.cpp tests/native_file_image.S -o build/native-file-test
	./build/native-file-test
	$(CXX) $(FLAGS) $(RESOURCE_INCLUDES) -c port/SysFileNative.cpp -o build/native-file.o
	$(CXX) $(FLAGS) $(RESOURCE_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_file_test.cpp -o build/native-file-probe.o
	$(CXX) -m64 -c tests/eh_host.S -o build/native-file-start.o
	$(CXX) -m64 -c tests/native_file_image.S -o build/native-file-image.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-file.elf build/native-file-start.o build/native-file.o build/native-file-probe.o build/native-file-image.o
	test -z "$$(nm -u build/native-file.elf)"
	./build/native-file.elf
	echo 'PASS 10000 standalone no-libc native SysFile resource suites and exact upstream image read'

# Native static packages and metadata; no dlopen or host filesystem.
CATALOG_INCLUDES = $(RESOURCE_INCLUDES) -I$(UPSTREAM)/api -I$(UPSTREAM)/interpreter/platform/unix
.PHONY: native-catalog-check
native-catalog-check: native-file-check
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(CATALOG_INCLUDES) port/SysFileNative.cpp port/SysFileSystemNative.cpp port/SysLibraryNative.cpp tests/native_catalog_test.cpp -o build/native-catalog-test
	./build/native-catalog-test
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -c port/SysFileSystemNative.cpp -o build/native-filesystem.o
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -c port/SysLibraryNative.cpp -o build/native-library.o
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_catalog_test.cpp -o build/native-catalog-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-catalog.elf build/native-file-start.o build/native-file.o build/native-filesystem.o build/native-library.o build/native-catalog-probe.o
	test -z "$$(nm -u build/native-catalog.elf)"
	./build/native-catalog.elf
	echo 'PASS 10000 standalone no-libc native catalog suites'

QUEUE_INCLUDES = $(RESOURCE_INCLUDES) -I$(UPSTREAM)/api -I$(UPSTREAM)/lib -Isrc
.PHONY: native-queue-check
native-queue-check: | build
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to the pinned r13938 tree'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-queue-source.txt
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -no-pie $(QUEUE_INCLUDES) port/LocalQueueNative.cpp port/MemoryPort.cpp src/heap.cpp src/activity.cpp src/switch.S tests/native_queue_test.cpp -pthread -o build/native-queue-test
	./build/native-queue-test
	$(CXX) $(FLAGS) $(QUEUE_INCLUDES) -c port/LocalQueueNative.cpp -o build/native-queue.o
	$(CXX) $(FLAGS) $(QUEUE_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_queue_test.cpp -o build/native-queue-probe.o
	$(CXX) $(FLAGS) -Isrc -Iport -c port/MemoryPort.cpp -o build/native-queue-memory.o
	$(CXX) $(FLAGS) -Isrc -c src/heap.cpp -o build/native-queue-heap.o
	$(CXX) $(FLAGS) -Isrc -c src/activity.cpp -o build/native-queue-activity.o
	$(CXX) $(FLAGS) -c src/runtime.cpp -o build/native-queue-runtime.o
	$(CXX) -m64 -c src/switch.S -o build/native-queue-switch.o
	$(CXX) -m64 -c tests/eh_host.S -o build/native-queue-start.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-queue.elf build/native-queue-start.o build/native-queue.o build/native-queue-probe.o build/native-queue-memory.o build/native-queue-heap.o build/native-queue-activity.o build/native-queue-runtime.o build/native-queue-switch.o
	test -z "$$(nm -u build/native-queue.elf)"
	./build/native-queue.elf
	echo 'PASS 100 standalone no-libc queue lifecycle/capacity suites, 102400 entries, 1000 cooperative wait/wake suites'

MACRO_INCLUDES = $(CATALOG_INCLUDES) -I$(UPSTREAM)/lib -Isrc
.PHONY: native-macro-check
native-macro-check: | build
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to pinned r13938 tree'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-macro-source.txt
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(MACRO_INCLUDES) port/LocalMacroNative.cpp port/LocalRegistrationNative.cpp port/SysFileNative.cpp port/SysLibraryNative.cpp port/MemoryPort.cpp src/heap.cpp tests/native_macro_test.cpp -o build/native-macro-test
	./build/native-macro-test
	$(CXX) $(EH_FLAGS) -ffunction-sections -fdata-sections $(MACRO_INCLUDES) -c port/LocalMacroNative.cpp -o build/native-macro.o
	$(CXX) $(FLAGS) $(MACRO_INCLUDES) -c port/LocalRegistrationNative.cpp -o build/native-registration.o
	$(CXX) $(FLAGS) $(MACRO_INCLUDES) -c port/SysFileNative.cpp -o build/native-macro-file.o
	$(CXX) $(FLAGS) $(MACRO_INCLUDES) -c port/SysLibraryNative.cpp -o build/native-macro-library.o
	$(CXX) $(EH_FLAGS) -ffunction-sections -fdata-sections $(MACRO_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_macro_test.cpp -o build/native-macro-probe.o
	$(MAKE) build/eh-host-start.o $(EH_BASE) build/eh-runtime.o build/stl-runtime.o
	$(LD) -m elf_x86_64 --gc-sections --eh-frame-hdr -T tests/eh_host.ld -o build/native-macro.elf build/eh-host-start.o build/native-macro.o build/native-registration.o build/native-macro-file.o build/native-macro-library.o build/native-macro-probe.o $(EH_BASE) build/eh-runtime.o build/stl-runtime.o $(EH_LIBS)
	test -z "$$(nm -u build/native-macro.elf)"
	./build/native-macro.elf
	echo 'PASS 1000 standalone no-libc macrospace and static registration suites (fixture translator)'

# Declared, private mutable working slots; no host filesystem or dynamic names.
.PHONY: native-slots-check
native-slots-check: native-catalog-check
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(CATALOG_INCLUDES) port/SysFileNative.cpp port/SysFileSystemNative.cpp tests/native_slots_test.cpp -o build/native-slots-test
	./build/native-slots-test
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_slots_test.cpp -o build/native-slots-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-slots.elf build/native-file-start.o build/native-file.o build/native-filesystem.o build/native-slots-probe.o
	test -z "$$(nm -u build/native-slots.elf)"
	./build/native-slots.elf
	echo 'PASS 10000 standalone no-libc bounded virtual file slot suites'

# Virtual names and private invocation lifetime. FileNameBuffer probe differs only in error hook.
NAME_INCLUDES = -include stdint.h -Wno-reorder $(CATALOG_INCLUDES) -I$(UPSTREAM)/interpreter/memory -Isrc
PACKAGE_INCLUDES = $(NAME_INCLUDES) -I$(UPSTREAM)/common -I$(UPSTREAM)/lib $(shell find "$(UPSTREAM)/interpreter" -type d 2>/dev/null | grep -vE '/platform/(windows|hosted|node|emscripten)' | sed 's/^/-I/')
PACKAGE_FLAGS = -Wno-unused-parameter -DOPSYS_LINUX -DLINUX -D_GNU_SOURCE -ffunction-sections -fdata-sections
.PHONY: native-names-check
native-names-check: native-slots-check
	python3 tests/prepare_filename_probe.py "$(UPSTREAM)/interpreter/memory/FileNameBuffer.cpp" build/FileNameBuffer.probe.cpp
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(NAME_INCLUDES) port/VirtualNamesNative.cpp port/SysFileNative.cpp port/SysFileSystemNative.cpp build/FileNameBuffer.probe.cpp tests/native_names_test.cpp -o build/native-names-test
	./build/native-names-test
	$(CXX) $(FLAGS) $(NAME_INCLUDES) -c port/VirtualNamesNative.cpp -o build/native-names.o
	$(CXX) $(FLAGS) $(NAME_INCLUDES) -c build/FileNameBuffer.probe.cpp -o build/native-filename-probe.o
	$(CXX) $(FLAGS) $(NAME_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_names_test.cpp -o build/native-names-probe.o
	$(MAKE) build/heap.o build/cxx_heap.o build/memory-port.o build/c_runtime.o build/runtime.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-names.elf build/native-file-start.o build/native-file.o build/native-filesystem.o build/native-names.o build/native-filename-probe.o build/native-names-probe.o build/heap.o build/cxx_heap.o build/memory-port.o build/c_runtime.o build/runtime.o
	test -z "$$(nm -u build/native-names.elf)"
	./build/native-names.elf
	echo 'PASS 10000 standalone no-libc virtual name and invocation reset suites'
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -c port/VirtualPackageNative.cpp -o build/native-package.o
	$(CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize=vptr -fno-omit-frame-pointer -no-pie $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -Wl,--gc-sections port/VirtualPackageNative.cpp port/VirtualNamesNative.cpp port/SysFileNative.cpp port/SysFileSystemNative.cpp build/FileNameBuffer.probe.cpp tests/native_search_path_test.cpp -o build/native-search-path-test
	./build/native-search-path-test

.PHONY: native-logs-check
native-logs-check: native-names-check
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(RESOURCE_INCLUDES) port/LogSlots.cpp port/SysFileNative.cpp tests/native_logs_test.cpp -o build/native-logs-test
	./build/native-logs-test
	$(CXX) $(FLAGS) $(RESOURCE_INCLUDES) -c port/LogSlots.cpp -o build/native-logs.o
	$(CXX) $(FLAGS) $(RESOURCE_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_logs_test.cpp -o build/native-logs-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-logs.elf build/native-file-start.o build/native-file.o build/native-logs.o build/native-logs-probe.o
	test -z "$$(nm -u build/native-logs.elf)"
	./build/native-logs.elf
	echo 'PASS 1000 standalone no-libc separate runtime/job log lifecycle suites'

# Exact upstream regex automaton and embedded package descriptor; no shared libraries.
REGEX_INCLUDES = -Iport -Isrc -I$(UPSTREAM)/api -I$(UPSTREAM)/api/platform/unix -I$(UPSTREAM)/common/platform/unix -I$(UPSTREAM)/extensions/rxregexp
REGEX_FLAGS = $(filter-out -ffreestanding -Werror,$(EH_FLAGS)) -include stdlib.h -ffunction-sections -fdata-sections -DOOREXX_EMBEDDED_PACKAGE
.PHONY: native-personality-check
native-personality-check: $(EH_BASE) build/eh-runtime.o build/stl-runtime.o build/eh-host-start.o
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to verified r13938'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-personality-source.txt
	sha256sum -c personality/classes.sha256
	cmp personality/classes/rxregexp.cls "$(UPSTREAM)/extensions/rxregexp/rxregexp.cls"
	cmp personality/classes/json.cls "$(UPSTREAM)/extensions/json/json.cls"
	cmp personality/classes/logicalwrapper.cls "$(UPSTREAM)/extensions/logicalwrapper/logicalwrapper.cls"
	@for f in automaton dblqueue rxregexp; do $(CXX) $(REGEX_FLAGS) $(REGEX_INCLUDES) -c "$(UPSTREAM)/extensions/rxregexp/$$f.cpp" -o "build/regexp-$$f.o" || exit; done
	$(CXX) $(EH_FLAGS) -ffunction-sections -fdata-sections $(REGEX_INCLUDES) -c port/PortableTextNative.cpp -o build/portable-text.o
	$(CXX) $(EH_FLAGS) -ffunction-sections -fdata-sections $(REGEX_INCLUDES) -c port/RegexPackageNative.cpp -o build/regexp-catalog.o
	$(CXX) $(EH_FLAGS) -ffunction-sections -fdata-sections $(REGEX_INCLUDES) -c port/SysLibraryNative.cpp -o build/regexp-library.o
	$(CXX) $(EH_FLAGS) -ffunction-sections -fdata-sections $(REGEX_INCLUDES) -Wno-sign-compare -c tests/native_regex_test.cpp -o build/regexp-test.o
	$(LD) -m elf_x86_64 --gc-sections --eh-frame-hdr -T tests/eh_host.ld -o build/regexp-test.elf build/eh-host-start.o $(EH_BASE) build/eh-runtime.o build/stl-runtime.o build/portable-text.o build/regexp-automaton.o build/regexp-dblqueue.o build/regexp-rxregexp.o build/regexp-catalog.o build/regexp-library.o build/regexp-test.o $(EH_LIBS)
	test -z "$$(nm -u build/regexp-test.elf)"
	test -z "$$(readelf -lW build/regexp-test.elf | grep -E ' (INTERP|TLS) ' || true)"
	timeout 30s build/regexp-test.elf
	echo 'PASS 1000 genuine upstream regex automaton suites; native static package descriptor; no linked libc'

# Legacy portable SysUtils semaphores: local namespace and cooperative activities.
.PHONY: native-semaphore-check
native-semaphore-check: | build
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to verified r13938'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-semaphore-source.txt
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -mno-red-zone -mgeneral-regs-only -no-pie $(REGEX_INCLUDES) port/LocalSemaphores.cpp src/activity.cpp src/switch.S tests/native_semaphores_test.cpp -pthread -o build/native-semaphore-test
	./build/native-semaphore-test
	$(CXX) $(FLAGS) $(REGEX_INCLUDES) -c port/LocalSemaphores.cpp -o build/native-semaphore.o
	$(CXX) $(FLAGS) $(REGEX_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_semaphores_test.cpp -o build/native-semaphore-probe.o
	$(MAKE) build/activity.o build/switch.o build/runtime.o build/eh-host-start.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-semaphore.elf build/eh-host-start.o build/native-semaphore.o build/native-semaphore-probe.o build/activity.o build/switch.o build/runtime.o
	test -z "$$(nm -u build/native-semaphore.elf)"
	./build/native-semaphore.elf
	echo 'PASS 1000 static no-libc typed semaphore suites'

# ROM1: externally supplied, closed PIC ELF modules; no dynamic loader.
ROM_CFLAGS = -O2 -fPIC -mno-red-zone -ffreestanding -fno-stack-protector -fno-asynchronous-unwind-tables -fno-unwind-tables -fvisibility=hidden
.PHONY: native-rom-check
native-rom-check: | build
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to verified r13938'; exit 2; }
	$(CC) $(ROM_CFLAGS) -c tests/rom_library_a.c -o build/rom-a.o
	$(CC) $(ROM_CFLAGS) -c tests/rom_library_b.c -o build/rom-b.o
	$(LD) -shared --no-undefined -z noexecstack --hash-style=sysv -T tests/rom_library.ld -o build/rom-a.so build/rom-a.o
	$(LD) -shared --no-undefined -z noexecstack --hash-style=sysv -T tests/rom_library.ld -o build/rom-b.so build/rom-b.o
	readelf -lWdWrWs build/rom-a.so build/rom-b.so > build/rom-elf-report.txt
	sha256sum build/rom-a.so build/rom-b.so > build/rom-before.sha256
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(CATALOG_INCLUDES) port/RomLibraries.cpp port/SysLibraryNative.cpp port/LibraryLogs.cpp tests/native_rom_test.cpp -o build/native-rom-test
	./build/native-rom-test
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -c port/RomLibraries.cpp -o build/native-rom.o
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -c port/SysLibraryNative.cpp -o build/native-rom-library.o
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -c port/LibraryLogs.cpp -o build/native-library-logs.o
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_rom_test.cpp -o build/native-rom-probe.o
	$(CXX) -m64 -c tests/rom_library_blob.S -o build/native-rom-blob.o
	$(MAKE) build/eh-host-start.o build/runtime.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-rom.elf build/eh-host-start.o build/native-rom.o build/native-rom-library.o build/native-library-logs.o build/native-rom-probe.o build/native-rom-blob.o build/runtime.o
	test -z "$$(nm -u build/native-rom.elf)"
	./build/native-rom.elf
	sha256sum -c build/rom-before.sha256
	echo 'PASS standalone no-libc ROM1 registry, execution and 20000 timestamped library console records'
	$(CXX) -std=c++17 -O2 -Wall -Wextra -Werror $(CATALOG_INCLUDES) port/RomLibraries.cpp port/SysLibraryNative.cpp tests/rom_audit.cpp -o build/rom-audit
	$(CC) -shared -fPIC tests/rom_incompatible.c -o build/rom-incompatible.so
	./build/rom-audit build/rom-a.so umi_sum umi_accumulate
	./build/rom-audit build/rom-b.so umi_product
	@rc=0; ./build/rom-audit build/rom-incompatible.so umi_incompatible || rc=$$?; test "$$rc" = 1

# Scoped library output shares the scheduler clock and survives cooperative switches.
.PHONY: native-console-route-check
native-console-route-check: native-rom-check
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -no-pie -mno-red-zone $(CATALOG_INCLUDES) -Isrc port/ConsoleRoute.cpp port/LogSlots.cpp port/SysFileNative.cpp port/LibraryLogs.cpp port/RomLibraries.cpp port/SysLibraryNative.cpp src/activity.cpp src/switch.S tests/native_console_route_test.cpp -o build/native-console-route-test
	./build/native-console-route-test
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) $(CATALOG_INCLUDES) -Isrc -c port/ConsoleRoute.cpp -o build/native-console-route.o
	$(CXX) $(FLAGS) -c port/LogSlots.cpp -o build/native-route-logs.o
	$(CXX) $(FLAGS) $(RESOURCE_INCLUDES) -c port/SysFileNative.cpp -o build/native-route-file.o
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -Isrc -DUMI_NATIVE_PROBE -c tests/native_console_route_test.cpp -o build/native-console-route-probe.o
	$(MAKE) build/activity.o build/switch.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-console-route.elf build/eh-host-start.o build/native-console-route.o build/native-route-logs.o build/native-route-file.o build/native-library-logs.o build/native-rom.o build/native-rom-library.o build/native-console-route-probe.o build/native-rom-blob.o build/activity.o build/switch.o build/runtime.o
	test -z "$$(nm -u build/native-console-route.elf)"
	./build/native-console-route.elf
	sha256sum -c build/rom-before.sha256
	echo 'PASS standalone no-libc scoped library console route'

# Fixed C locale, binary64 floor, tokenisation and native diagnostic routines.
.PHONY: native-ctext-check
native-ctext-check: build/eh-host-start.o
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to verified r13938'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-ctext-source.txt
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=undefined -fno-omit-frame-pointer -no-pie $(REGEX_INCLUDES) -c port/NativeCText.cpp -o build/native-ctext-host.o
	$(OBJCOPY) $(foreach s,abs floor strtok strerror localeconv,--redefine-sym $(s)=umi_$(s)) build/native-ctext-host.o
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=undefined -fno-omit-frame-pointer -no-pie $(REGEX_INCLUDES) port/NativeDiagnostics.cpp tests/native_ctext_test.cpp build/native-ctext-host.o -o build/native-ctext-test
	./build/native-ctext-test
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx $(REGEX_INCLUDES) -c port/NativeCText.cpp -o build/native-ctext.o
	$(CXX) $(FLAGS) $(REGEX_INCLUDES) -c port/NativeDiagnostics.cpp -o build/native-diagnostics.o
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx $(REGEX_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_ctext_test.cpp -o build/native-ctext-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-ctext.elf build/eh-host-start.o build/native-ctext.o build/native-diagnostics.o build/native-ctext-probe.o
	test -z "$$(nm -u build/native-ctext.elf)"
	./build/native-ctext.elf
	echo 'PASS 10000 static no-libc C-text/floor suites and typed diagnostic routines'

# Actual core Alarm/Ticker typed method ABI, backed by the cooperative clock.
.PHONY: native-timers-check
native-timers-check: build/eh-host-start.o build/activity.o build/switch.o build/runtime.o
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to verified r13938'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-timers-source.txt
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -no-pie -mno-red-zone -mgeneral-regs-only $(REGEX_INCLUDES) port/NativeTimers.cpp src/activity.cpp src/switch.S tests/native_timers_test.cpp -pthread -o build/native-timers-test
	./build/native-timers-test
	$(CXX) $(FLAGS) $(REGEX_INCLUDES) -c port/NativeTimers.cpp -o build/native-timers.o
	$(CXX) $(FLAGS) $(REGEX_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_timers_test.cpp -o build/native-timers-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-timers.elf build/eh-host-start.o build/native-timers.o build/native-timers-probe.o build/activity.o build/switch.o build/runtime.o
	test -z "$$(nm -u build/native-timers.elf)"
	./build/native-timers.elf
	echo 'PASS 1000 standalone no-libc typed Alarm/Ticker suites'

# UTC anchor and actual upstream calendar object. No host calendar in native image.
.PHONY: native-calendar-check
native-calendar-check: build/eh-host-start.o build/activity.o build/switch.o build/runtime.o
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to verified r13938'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-calendar-source.txt
	$(CXX) $(FLAGS) -Isrc -Iport -c port/NativeCalendar.cpp -o build/native-calendar.o
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -c port/NativeCalendarRexx.cpp -o build/native-calendar-rexx.o
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -c $(UPSTREAM)/interpreter/classes/support/RexxDateTime.cpp -o build/native-calendar-date.o
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_calendar_test.cpp -o build/native-calendar-probe.o
	$(LD) -m elf_x86_64 --gc-sections -T tests/eh_host.ld -o build/native-calendar.elf build/eh-host-start.o build/native-calendar.o build/native-calendar-rexx.o build/native-calendar-date.o build/native-calendar-probe.o build/activity.o build/switch.o build/runtime.o
	test -z "$$(nm -u build/native-calendar.elf)"
	./build/native-calendar.elf
	echo 'PASS 100000 static no-libc Gregorian anchor suites with genuine RexxDateTime'
	$(CXX) -std=c++17 -O1 -g -fsanitize=undefined -fno-sanitize=vptr -fno-omit-frame-pointer -fno-builtin -no-pie -Isrc -Iport -c port/NativeCalendar.cpp -o build/native-calendar-host.o
	$(OBJCOPY) --redefine-sym time=umi_test_time build/native-calendar-host.o
	$(CXX) -std=c++17 -O1 -g -fsanitize=undefined -fno-sanitize=vptr -fno-omit-frame-pointer -no-pie -mno-red-zone $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -Wl,--gc-sections port/NativeCalendarRexx.cpp $(UPSTREAM)/interpreter/classes/support/RexxDateTime.cpp tests/native_calendar_test.cpp src/activity.cpp build/switch.o build/native-calendar-host.o -pthread -o build/native-calendar-test
	./build/native-calendar-test

.PHONY: native-iterator-check
native-iterator-check: native-names-check
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie $(NAME_INCLUDES) port/VirtualIteratorNative.cpp port/SysFileNative.cpp port/SysFileSystemNative.cpp build/FileNameBuffer.probe.cpp tests/native_iterator_test.cpp -o build/native-iterator-test
	./build/native-iterator-test
	$(CXX) $(FLAGS) $(NAME_INCLUDES) -c port/VirtualIteratorNative.cpp -o build/native-iterator.o
	$(CXX) $(FLAGS) $(NAME_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_iterator_test.cpp -o build/native-iterator-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-iterator.elf build/native-file-start.o build/native-file.o build/native-filesystem.o build/native-iterator.o build/native-filename-probe.o build/native-iterator-probe.o build/heap.o build/cxx_heap.o build/memory-port.o build/c_runtime.o build/runtime.o
	test -z "$$(nm -u build/native-iterator.elf)"
	./build/native-iterator.elf
	echo 'PASS 1000 standalone no-libc virtual iterator suites'

# Genuine common SysFileTree search/format plumbing with native platform half.
.PHONY: native-tree-check
native-tree-check: native-iterator-check
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-tree-source.txt
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) -DORX_VER=5 -DORX_REL=3 -DORX_MOD=0 $(PACKAGE_INCLUDES) -c port/VirtualTreeNative.cpp -o build/native-tree.o
	$(CXX) $(filter-out -ffreestanding -Werror,$(EH_FLAGS)) $(PACKAGE_FLAGS) -DORX_VER=5 -DORX_REL=3 -DORX_MOD=0 $(PACKAGE_INCLUDES) -c $(UPSTREAM)/interpreter/runtime/RexxUtilCommon.cpp -o build/native-tree-common.o
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) -DORX_VER=5 -DORX_REL=3 -DORX_MOD=0 $(PACKAGE_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_tree_test.cpp -o build/native-tree-probe.o
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(NAME_INCLUDES) -c build/FileNameBuffer.probe.cpp -o build/native-tree-filename.o
	$(MAKE) build/eh-host-start.o $(EH_BASE) build/eh-runtime.o build/stl-runtime.o
	$(LD) -m elf_x86_64 --gc-sections --eh-frame-hdr -T tests/eh_host.ld -o build/native-tree.elf build/eh-host-start.o build/native-tree.o build/native-tree-common.o build/native-tree-probe.o build/native-file.o build/native-filesystem.o build/native-iterator.o build/native-names.o build/native-tree-filename.o $(EH_BASE) build/eh-runtime.o build/stl-runtime.o $(EH_LIBS)
	test -z "$$(nm -u build/native-tree.elf)"
	./build/native-tree.elf
	echo 'PASS 1000 standalone no-libc genuine TreeFinder suites'
	$(CXX) -std=c++17 -O1 -g -fsanitize=address,undefined --param asan-globals=0 -fno-sanitize=vptr -fno-omit-frame-pointer -no-pie $(PACKAGE_FLAGS) -DORX_VER=5 -DORX_REL=3 -DORX_MOD=0 $(PACKAGE_INCLUDES) -Wl,--gc-sections port/VirtualTreeNative.cpp $(UPSTREAM)/interpreter/runtime/RexxUtilCommon.cpp port/VirtualIteratorNative.cpp port/VirtualNamesNative.cpp port/SysFileNative.cpp port/SysFileSystemNative.cpp build/FileNameBuffer.probe.cpp tests/native_tree_test.cpp -o build/native-tree-test
	./build/native-tree-test

# Native process identity and private environment; no host process services.
.PHONY: native-lifecycle-check
native-lifecycle-check: build/eh-host-start.o
	@test -n "$(UPSTREAM)" || { echo 'Set UPSTREAM to verified r13938'; exit 2; }
	sh tests/source_inventory.sh "$(UPSTREAM)" > build/native-lifecycle-source.txt
	python3 tests/prepare_filename_probe.py "$(UPSTREAM)/interpreter/memory/FileNameBuffer.cpp" build/FileNameBuffer.probe.cpp
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -c port/NativeLifecycle.cpp -o build/native-lifecycle.o
	$(CXX) $(filter-out -ffreestanding,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -DUMI_NATIVE_PROBE -c tests/native_lifecycle_test.cpp -o build/native-lifecycle-probe.o
	$(CXX) $(FLAGS) $(NAME_INCLUDES) -c build/FileNameBuffer.probe.cpp -o build/native-filename-probe.o
	$(MAKE) $(EH_BASE) build/eh-runtime.o build/stl-runtime.o
	$(LD) -m elf_x86_64 --gc-sections --eh-frame-hdr -T tests/eh_host.ld -o build/native-lifecycle.elf build/eh-host-start.o build/native-lifecycle.o build/native-lifecycle-probe.o build/native-filename-probe.o $(EH_BASE) build/eh-runtime.o build/stl-runtime.o $(EH_LIBS)
	test -z "$$(nm -u build/native-lifecycle.elf)"
	./build/native-lifecycle.elf
	echo 'PASS 1000 standalone no-libc private environment/platform lifecycle suites'
	$(CXX) -std=c++17 -O1 -g -fsanitize=address,undefined -fno-sanitize=vptr -fno-omit-frame-pointer -no-pie $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -Wl,--gc-sections port/NativeLifecycle.cpp build/FileNameBuffer.probe.cpp tests/native_lifecycle_test.cpp -o build/native-lifecycle-test
	./build/native-lifecycle-test

.PHONY: native-instance-check
native-instance-check: native-lifecycle-check
	$(CXX) $(filter-out -ffreestanding -Werror,$(EH_FLAGS)) $(PACKAGE_FLAGS) $(PACKAGE_INCLUDES) -c port/NativeInstance.cpp -o build/native-instance.o

.PHONY: native-stdio-check
native-stdio-check: build/eh-host-start.o
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Iport -c port/NativeStdio.cpp -o build/native-stdio-host.o
	$(OBJCOPY) $(foreach s,snprintf vfprintf vprintf fprintf printf fwrite fflush stdout stderr __isoc23_sscanf,--redefine-sym $(s)=umi_$(s)) build/native-stdio-host.o
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Iport tests/native_stdio_test.cpp port/LogSlots.cpp build/native-stdio-host.o -o build/native-stdio-test
	./build/native-stdio-test
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx -Iport -c port/NativeStdio.cpp -o build/native-stdio.o
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx -Iport -DUMI_NATIVE_PROBE -DUMI_FORMAT_HASH=0xd864dc586892aa94ull -c tests/native_stdio_test.cpp -o build/native-stdio-probe.o
	$(CXX) $(FLAGS) -Iport -c port/LogSlots.cpp -o build/native-stdio-logs.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-stdio.elf build/eh-host-start.o build/native-stdio.o build/native-stdio-probe.o build/native-stdio-logs.o
	test -z "$$(nm -u build/native-stdio.elf)"
	./build/native-stdio.elf

.PHONY: native-stdio-route-check
native-stdio-route-check: native-stdio-check native-console-route-check
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=undefined -fno-omit-frame-pointer -no-pie -Iport -c port/NativeStdio.cpp -o build/native-stdio-route-host.o
	$(OBJCOPY) $(foreach s,snprintf vfprintf vprintf fprintf printf fwrite fflush stdout stderr __isoc23_sscanf,--redefine-sym $(s)=umi_$(s)) build/native-stdio-route-host.o
	$(CXX) -std=c++17 -O1 -g -Wall -Wextra -Werror -fsanitize=undefined -fno-omit-frame-pointer -no-pie -mno-red-zone $(CATALOG_INCLUDES) -Isrc -DUMI_STDIO_ROUTE port/ConsoleRoute.cpp port/LogSlots.cpp port/SysFileNative.cpp port/LibraryLogs.cpp port/RomLibraries.cpp port/SysLibraryNative.cpp src/activity.cpp src/switch.S tests/native_console_route_test.cpp build/native-stdio-route-host.o -o build/native-stdio-route-test
	./build/native-stdio-route-test
	$(CXX) $(FLAGS) $(CATALOG_INCLUDES) -Isrc -DUMI_NATIVE_PROBE -DUMI_STDIO_ROUTE -c tests/native_console_route_test.cpp -o build/native-stdio-route-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-stdio-route.elf build/eh-host-start.o build/native-stdio.o build/native-console-route.o build/native-route-logs.o build/native-route-file.o build/native-library-logs.o build/native-rom.o build/native-rom-library.o build/native-stdio-route-probe.o build/native-rom-blob.o build/activity.o build/switch.o build/runtime.o
	test -z "$$(nm -u build/native-stdio-route.elf)"
	./build/native-stdio-route.elf
	sha256sum -c build/rom-before.sha256
	echo 'PASS standalone no-libc stdio route'

.PHONY: native-strtod-check
native-strtod-check: build/eh-host-start.o build/runtime.o
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -c port/NativeStrtod.cpp -o build/native-strtod-host.o
	$(OBJCOPY) --redefine-sym strtod=umi_strtod build/native-strtod-host.o
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie tests/native_strtod_test.cpp build/native-strtod-host.o -o build/native-strtod-test
	./build/native-strtod-test
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx -c port/NativeStrtod.cpp -o build/native-strtod.o
	$(CXX) $(filter-out -mgeneral-regs-only,$(FLAGS)) -msse2 -mno-avx -DUMI_NATIVE_PROBE -DUMI_PARSE_HASH=0x550952789a9a2127ull -c tests/native_strtod_test.cpp -o build/native-strtod-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-strtod.elf build/eh-host-start.o build/native-strtod.o build/native-strtod-probe.o build/runtime.o
	test -z "$$(nm -u build/native-strtod.elf)"
	./build/native-strtod.elf

.PHONY: native-process-check
native-process-check: native-strtod-check
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Iport -c port/NativeProcess.cpp -o build/native-process-host.o
	$(OBJCOPY) $(foreach s,rand srand clock getpid,--redefine-sym $(s)=umi_$(s)) build/native-process-host.o
	$(CXX) -std=c++17 -O2 -g -Wall -Wextra -Werror -fno-builtin -fsanitize=address,undefined -fno-omit-frame-pointer -no-pie -Iport tests/native_process_test.cpp build/native-process-host.o -o build/native-process-test
	./build/native-process-test
	$(CXX) $(FLAGS) -Iport -c port/NativeProcess.cpp -o build/native-process.o
	$(CXX) $(FLAGS) -Iport -DUMI_NATIVE_PROBE -c tests/native_process_test.cpp -o build/native-process-probe.o
	$(LD) -m elf_x86_64 -T tests/eh_host.ld -o build/native-process.elf build/eh-host-start.o build/native-process.o build/native-process-probe.o
	test -z "$$(nm -u build/native-process.elf)"
	./build/native-process.elf

.PHONY: native-full-check
native-full-check:
	UPSTREAM="$(UPSTREAM)" CXX="$(CXX)" LD="$(LD)" sh tests/native_full_check.sh
