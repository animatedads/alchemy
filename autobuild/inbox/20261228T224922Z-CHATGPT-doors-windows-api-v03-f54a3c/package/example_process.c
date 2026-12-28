#include <windows.h>

int main(void) {
    if (GetCurrentProcessId() == 4242 &&
        GetCurrentThreadId() == 1 && IsDebuggerPresent() == FALSE)
        return 0;
    return 1;
}
