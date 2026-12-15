#pragma once
#include <stddef.h>
#include <stdint.h>
namespace umi {
// Experimental single-vCPU, cooperative stackful activity substrate.
// Not POSIX; no interrupts, general TLS or AVX support.
// Exception globals are reserved for the separate experimental GCC runtime.
// x87/SSE state is private to each activity.
using ActivityId = uint64_t;
using Entry = void (*)(void *);
// First two members match the GCC Itanium ABI exception globals.
struct ExceptionState { void *caught=nullptr; unsigned uncaught=0; int error=0; };
static_assert(offsetof(ExceptionState,uncaught)==8 && sizeof(ExceptionState)==16,"x86-64 EH state layout");
struct Clock {
    uint64_t (*now)(void *); // monotonic microseconds
    void (*idle_until)(void *, uint64_t); // return after advancing clock or external wake
    void *context;
};
enum class Wait { signaled, timeout, blocked };
struct LibraryLogContext;
class LibraryConsoleScope;
class Activities {
    friend class LibraryConsoleScope;
    enum State { free_slot, ready, running, waiting, done };
    struct Slot {
        uintptr_t sp;
        uintptr_t low, high;
        ActivityId id;
        Entry entry;
        void *arg;
        const void *key;
        State state;
        bool timed;
        uint64_t deadline;
        Wait result;
        alignas(16) unsigned char fp[512]{};
        ExceptionState exception{};
        const LibraryLogContext *console_context=nullptr;
    } slots_[4]{};
    unsigned current_ = 0;
    ActivityId next_ = 2;
    static Activities *active_;
    Clock clock_{};
    uint64_t last_ = 0;
    uint64_t now();
    void expire(uint64_t);
    Wait park_impl(const void *, bool, uint64_t);
    int find(ActivityId id) const;
    bool switch_next();
    [[noreturn]] static void trampoline();
public:
    static Activities *active() { return active_; }
    bool init(void *root_low, size_t root_size, Clock clock = {});
    ActivityId spawn(void *stack, size_t bytes, Entry entry, void *arg);
    ExceptionState &exception_state() { return slots_[current_].exception; }
    ActivityId current() const { return slots_[current_].id; }
    bool bounds(uintptr_t &low, size_t &size) const;
    bool yield();
    bool park(const void *key);
    Wait park_until(const void *key, uint64_t deadline);
    uint64_t deadline_after(uint64_t microseconds);
    bool has_clock() const { return clock_.now != nullptr; }
    // Same clock and backwards-time fence as cooperative deadlines.
    bool sample_clock(uint64_t &);
    const LibraryLogContext *library_console_context() const { return active_==this ? slots_[current_].console_context : nullptr; }
    void wake_all(const void *key);
    bool join(ActivityId id);
    bool finished(ActivityId id) const;
    bool has_waiters(const void *key) const;
    bool close();
};
// Manual-reset event, recursive mutex: model the upstream ooRexx semantics.
class Event {
    bool posted_ = false;
public:
    bool posted() const { return posted_; }
    void post(Activities &a) { posted_ = true; a.wake_all(this); }
    void reset() { posted_ = false; }
    bool wait(Activities &a) { while (!posted_) if (!a.park(this)) return false; return true; }
    Wait wait_for(Activities &a, uint64_t us);
};
class Mutex {
    ActivityId owner_ = 0;
    unsigned depth_ = 0;
public:
    bool held() const { return owner_!=0; }
    bool try_lock(Activities &a);
    bool lock(Activities &a) { while (!try_lock(a)) if (!a.park(this)) return false; return true; }
    bool unlock(Activities &a);
    Wait lock_for(Activities &a, uint64_t us);
};
unsigned guard_selftest(Activities &a, void *stack1, void *stack2, size_t bytes);
unsigned fp_selftest(Activities &a, void *stack1, void *stack2, size_t bytes);
unsigned timing_selftest(Activities &a, void *stack1, void *stack2, size_t bytes);
unsigned activity_selftest(Activities &a, void *stack1, void *stack2, void *stack3, size_t bytes);
}
