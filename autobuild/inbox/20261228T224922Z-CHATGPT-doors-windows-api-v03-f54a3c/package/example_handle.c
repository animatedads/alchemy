#include <windows.h>

int main(void) {
    SetLastError(77);
    HANDLE h = CreateFileA("C:\\notes.txt", 0, 0, NULL, OPEN_EXISTING, 0, 0);
    if (h == INVALID_HANDLE_VALUE)
        return 1;
    DWORD before = GetLastError();
    DWORD kind = GetFileType(h);
    BOOL closed = CloseHandle(h);
    DWORD after = GetFileType(h);
    DWORD error = GetLastError();
    if (before == 77 && kind == FILE_TYPE_DISK && closed &&
        after == 0 && error == ERROR_INVALID_HANDLE)
        return 0;
    return 1;
}
