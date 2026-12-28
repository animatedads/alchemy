#include <windows.h>

int main(void) {
    HANDLE h = CreateFileA("C:\\new.txt", 0, 0, NULL, CREATE_NEW, 0, 0);
    if (h == INVALID_HANDLE_VALUE)
        return 1;
    if (!CloseHandle(h))
        return 2;
    h = CreateFileA("C:\\new.txt", 0, 0, NULL, CREATE_NEW, 0, 0);
    if (h != INVALID_HANDLE_VALUE)
        return 3;
    if (GetLastError() != ERROR_FILE_EXISTS)
        return 4;
    return 0;
}
