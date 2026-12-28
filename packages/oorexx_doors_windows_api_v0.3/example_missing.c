#include <windows.h>

int main(void) {
    DWORD attrs = GetFileAttributesA("C:\\not-here.txt");
    DWORD error = GetLastError();
    if (attrs == INVALID_FILE_ATTRIBUTES && error == ERROR_FILE_NOT_FOUND)
        return 0;
    return 1;
}
