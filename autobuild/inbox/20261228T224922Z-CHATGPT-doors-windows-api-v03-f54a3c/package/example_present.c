#include <windows.h>

int main(void) {
    SetLastError(123);
    DWORD attrs = GetFileAttributesA("C:\\notes.txt");
    DWORD error = GetLastError();
    if (attrs == FILE_ATTRIBUTE_ARCHIVE && error == 123)
        return 0;
    return 1;
}
