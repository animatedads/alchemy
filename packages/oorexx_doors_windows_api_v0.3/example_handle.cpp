typedef unsigned int DWORD;
typedef int BOOL;
typedef long long HANDLE;
static const HANDLE INVALID_HANDLE_VALUE = -1;
static const DWORD FILE_TYPE_DISK = 1;
static const DWORD ERROR_INVALID_HANDLE = 6;
static const DWORD OPEN_EXISTING = 3;

HANDLE CreateFileA(const char *path, DWORD access, DWORD share, void *security,
                   DWORD disposition, DWORD flags, HANDLE templateFile);
DWORD GetLastError();
void SetLastError(DWORD error);
DWORD GetFileType(HANDLE handle);
BOOL CloseHandle(HANDLE handle);

int main() {
    SetLastError(77);
    HANDLE h = CreateFileA("C:\\notes.txt", 0, 0, 0, OPEN_EXISTING, 0, 0);
    if (h == INVALID_HANDLE_VALUE) return 1;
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
