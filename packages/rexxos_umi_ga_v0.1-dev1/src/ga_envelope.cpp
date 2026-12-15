// ga_envelope.cpp -- flat C view of the µMI's own ABI 1 envelope parser (vendor/umi_mail, rexxos_micro_mi dev37,
// ChatGPT, unchanged) for the assembler shell.  Architecture: Tom Dyer.  Shim: Claude (Opus 5.5), 15 Dec 2026.
// Reuse, not a rewrite: the parser carries the estate's malformed-record qualification.  No GA logic here.
#include "../vendor/umi_mail/envelope.hpp"
struct ga_invocation {                     // offsets are read by ga_guest.asm
    uint32_t op, pad;                      // 0: 0 LOAD, 1 RUN
    uint64_t gen, inv, step, attempt, deadline_ms;           // 8 .. 40
    const char *pkg; uint64_t pkg_n;       // 48, 56
    const char *entry; uint64_t entry_n;   // 64, 72
    const char *job; uint64_t job_n;       // 80, 88
    const char *keys; uint64_t keys_n;     // 96, 104
    uint64_t off, len;                     // 112, 120
};
static_assert(sizeof(ga_invocation) == 128, "ga_invocation layout");
extern "C" int ga_envelope_parse(const char *p, uint32_t n, uint64_t gen, uint64_t inv, uint64_t cap, ga_invocation *o) {
    umi_mail::Invocation x{};
    if (!umi_mail::parse(p, n, gen, inv, cap, x)) return 0;
    o->op = x.op == umi_mail::Op::Run ? 1 : 0; o->pad = 0;
    o->gen = x.gen; o->inv = x.inv; o->step = x.step; o->attempt = x.attempt; o->deadline_ms = x.deadline_ms;
    o->pkg = x.package_sha.p; o->pkg_n = x.package_sha.n; o->entry = x.entry.p; o->entry_n = x.entry.n;
    o->job = x.job.p; o->job_n = x.job.n; o->keys = x.keys.p; o->keys_n = x.keys.n;
    o->off = x.bulk.off; o->len = x.bulk.len;
    return 1;
}
