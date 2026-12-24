#pragma once
namespace umi {
// Called only after all invocation activities have stopped. Never discards a live wait.
bool reset_native_timers();
}
