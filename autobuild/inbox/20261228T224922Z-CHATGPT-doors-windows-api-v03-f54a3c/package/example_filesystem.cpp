typedef unsigned int DWORD;
typedef int BOOL;
typedef long long HANDLE;
static const HANDLE INVALID_HANDLE_VALUE = -1;
static const DWORD CREATE_NEW = 1;
static const DWORD ERROR_ALREADY_EXISTS = 183;
static const DWORD ERROR_DIR_NOT_EMPTY = 145;
static const DWORD ERROR_FILE_NOT_FOUND = 2;
static const DWORD FILE_ATTRIBUTE_NORMAL = 128;
static const DWORD INVALID_FILE_ATTRIBUTES = 4294967295;
BOOL CreateDirectoryA(const char *path, void *security);
HANDLE CreateFileA(const char *path, DWORD access, DWORD share, void *security,
                   DWORD disposition, DWORD flags, HANDLE templateFile);
BOOL CloseHandle(HANDLE handle);
BOOL RemoveDirectoryA(const char *path);
DWORD GetLastError();
BOOL SetFileAttributesA(const char *path, DWORD attributes);
DWORD GetFileAttributesA(const char *path);
BOOL MoveFileA(const char *from, const char *to);
BOOL DeleteFileA(const char *path);

int main() {
    if (!CreateDirectoryA("C:\\data", 0)) return 1;
    if (CreateDirectoryA("C:\\data", 0)) return 2;
    if (GetLastError() != ERROR_ALREADY_EXISTS) return 3;
    HANDLE h = CreateFileA("C:\\data\\one.txt", 0, 0, 0, CREATE_NEW, 0, 0);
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
