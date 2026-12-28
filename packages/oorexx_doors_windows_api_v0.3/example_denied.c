#include <windows.h>

int main(void) {
    DWORD attrs = GetFileAttributesA("C:\\secret.txt");
    if (attrs == INVALID_FILE_ATTRIBUTES && GetLastError() == ERROR_ACCESS_DENIED)
        return 0;
    return 1;
}
