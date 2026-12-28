typedef unsigned int DWORD;
DWORD GetCurrentProcessId();
DWORD GetCurrentThreadId();
int IsDebuggerPresent();

int main() {
    if (GetCurrentProcessId() == 4242 &&
        GetCurrentThreadId() == 1 && !IsDebuggerPresent())
        return 0;
    return 1;
}
