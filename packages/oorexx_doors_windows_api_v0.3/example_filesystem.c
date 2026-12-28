#include <windows.h>

int main(void) {
    if (!CreateDirectoryA("C:\\data", NULL)) return 1;
    if (CreateDirectoryA("C:\\data", NULL)) return 2;
    if (GetLastError() != ERROR_ALREADY_EXISTS) return 3;
    HANDLE h = CreateFileA("C:\\data\\one.txt", 0, 0, NULL, CREATE_NEW, 0, 0);
    if (h == INVALID_HANDLE_VALUE) return 4;
    if (!CloseHandle(h)) return 5;
    if (RemoveDirectoryA("C:\\data")) return 6;
    if (GetLastError() != ERROR_DIR_NOT_EMPTY) return 7;
    if (!SetFileAttributesA("C:\\data\\one.txt", FILE_ATTRIBUTE_NORMAL)) return 8;
    if (GetFileAttributesA("C:\\data\\one.txt") != FILE_ATTRIBUTE_NORMAL) return 9;
    if (!MoveFileA("C:\\data\\one.txt", "C:\\data\\two.txt")) return 10;
    if (GetFileAttributesA("C:\\data\\one.txt") != INVALID_FILE_ATTRIBUTES) return 11;
    if (GetLastError() != ERROR_FILE_NOT_FOUND) return 12;
    if (!DeleteFileA("C:\\data\\two.txt")) return 13;
    if (!RemoveDirectoryA("C:\\data")) return 14;
    return 0;
}
