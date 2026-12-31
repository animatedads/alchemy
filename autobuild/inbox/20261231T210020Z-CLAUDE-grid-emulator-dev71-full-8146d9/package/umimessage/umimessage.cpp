// umimessage: the message slot between a uMI and its MI (µMI mailbox ABI 2: the service pages of the UP and DOWN banks).
// rexxos_grid_emulator v0.1-dev68.  Architecture: Tom Dyer.  The slot's layout and its order of publication: ChatGPT and
// Claude (docs/mailbox.abi2-proposal.md of rexxos_micro_mi).  This library: Claude (Opus 5.6), 24 Dec 2026.
//
// dev70: operations 17 to 19 use the wide slot, 1 MiB at 0x100000 of each bank; 1 to 3 the 4096 bytes of dev68.
// UmiSlot(operation, bytes) puts one message of at most 1 MiB into UP, waits for the MI's answer in DOWN, and returns
// the answer's status as four bytes, low byte first, and its data.  One message is out at a time.  For the ooRexx guest over
// the banks only: the addresses are that guest's.  Closed: no import, no operating system call.
#include "oorexxapi.h"
#include <stddef.h>
#include <stdint.h>
namespace {
constexpr uintptr_t DOWN = 0x100000000ULL, UP = 0x101000000ULL;
constexpr size_t RUN = 0x1000, HEAD = 0x3000, DATA = 0x4000, MOST = 4096, WIDE = 0x100000;
volatile uint8_t *const d = reinterpret_cast<volatile uint8_t *>(DOWN);
volatile uint8_t *const u = reinterpret_cast<volatile uint8_t *>(UP);
uint64_t get8(const volatile uint8_t *p) { return *reinterpret_cast<const volatile uint64_t *>(p); }
uint32_t get4(const volatile uint8_t *p) { return *reinterpret_cast<const volatile uint32_t *>(p); }
void put8(volatile uint8_t *p, uint64_t v) { *reinterpret_cast<volatile uint64_t *>(p) = v; }
void put4(volatile uint8_t *p, uint32_t v) { *reinterpret_cast<volatile uint32_t *>(p) = v; }
void copy(void *t, const void *f, size_t n) { asm volatile("rep movsb" : "+D"(t), "+S"(f), "+c"(n) : : "memory"); }
uint64_t sequence = 0;
RexxObjectPtr bad(RexxCallContext *c, const char *why) { c->RaiseException1(Rexx_Error_Incorrect_call_user_defined, c->String(why)); return NULLOBJECT; }
}
RexxRoutine2(RexxObjectPtr, UmiSlot, uint32_t, operation, RexxStringObject, data) {
    const char *p = context->StringData(data); size_t n = context->StringLength(data);
    const bool wide = operation > 16;
    const size_t most = wide ? WIDE : MOST, at = wide ? WIDE : DATA;
    if (n > most) return bad(context, wide ? "UmiSlot: more than 1 MiB" : "UmiSlot: more than 4096 bytes");
    uint64_t gen = get8(d + 8), inv = get8(d + RUN), s = ++sequence;
    copy(reinterpret_cast<uint8_t *>(UP + at), p, n);
    put8(u + HEAD + 8, gen); put8(u + HEAD + 16, inv); put4(u + HEAD + 24, uint32_t(n)); put4(u + HEAD + 28, operation);
    __atomic_store_n(reinterpret_cast<volatile uint64_t *>(u + HEAD), s, __ATOMIC_RELEASE);      // the sequence last: now it is said
    while (__atomic_load_n(reinterpret_cast<const volatile uint64_t *>(d + HEAD), __ATOMIC_ACQUIRE) != s) __builtin_ia32_pause();
    uint32_t len = get4(d + HEAD + 24);
    if (get8(d + HEAD + 8) != gen || get8(d + HEAD + 16) != inv || len > most) return bad(context, "UmiSlot: the answer is not for this run");
    RexxBufferStringObject r = context->NewBufferString(4 + len);
    if (r == NULLOBJECT) return bad(context, "UmiSlot: no memory for the answer");
    uint32_t st = get4(d + HEAD + 28);
    char *b = reinterpret_cast<char *>(context->BufferStringData(r));
    for (int i = 0; i < 4; i++) b[i] = char(st >> (8 * i));
    copy(b + 4, reinterpret_cast<const uint8_t *>(DOWN + at), len);
    return context->FinishBufferString(r, 4 + len);
}
RexxRoutineEntry umimessage_routines[] = { REXX_TYPED_ROUTINE(UmiSlot, UmiSlot), REXX_LAST_ROUTINE() };
RexxPackageEntry umimessage_package_entry = { STANDARD_PACKAGE_HEADER REXX_INTERPRETER_4_0_0, "umimessage", "0.1", nullptr, nullptr, umimessage_routines, nullptr };
extern "C" __attribute__((visibility("default"))) RexxPackageEntry *RexxGetPackage(void) { return &umimessage_package_entry; }
