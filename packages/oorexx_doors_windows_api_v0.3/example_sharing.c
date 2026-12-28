#include <windows.h>

int main(void) {
    HANDLE first = CreateFileA("C:\\notes.txt", FILE_READ_DATA, 0,
                               NULL, OPEN_EXISTING, 0, 0);
    if (first == INVALID_HANDLE_VALUE) return 1;
    HANDLE second = CreateFileA("C:\\notes.txt", FILE_WRITE_DATA,
                                FILE_SHARE_READ | FILE_SHARE_WRITE,
                                NULL, OPEN_EXISTING, 0, 0);
    if (second != INVALID_HANDLE_VALUE) return 2;
    if (GetLastError() != ERROR_SHARING_VIOLATION) return 3;
    if (!CloseHandle(first)) return 4;
    return 0;
}
