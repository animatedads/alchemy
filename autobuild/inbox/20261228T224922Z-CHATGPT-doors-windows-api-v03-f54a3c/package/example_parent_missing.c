#include <windows.h>

int main(void) {
    DWORD attrs = GetFileAttributesA("C:\\not-a-directory\\file.txt");
    if (attrs == INVALID_FILE_ATTRIBUTES && GetLastError() == ERROR_PATH_NOT_FOUND)
        return 0;
    return 1;
}
