typedef unsigned int DWORD;
typedef long long HANDLE;
static const HANDLE INVALID_HANDLE_VALUE = -1;
static const DWORD FILE_READ_DATA = 1;
static const DWORD FILE_WRITE_DATA = 2;
static const DWORD FILE_SHARE_READ = 1;
static const DWORD FILE_SHARE_WRITE = 2;
static const DWORD ERROR_SHARING_VIOLATION = 32;
static const DWORD OPEN_EXISTING = 3;
HANDLE CreateFileA(const char *path, DWORD access, DWORD share, void *security,
                   DWORD disposition, DWORD flags, HANDLE templateFile);
DWORD GetLastError();
int CloseHandle(HANDLE handle);

int main() {
    HANDLE first = CreateFileA("C:\\notes.txt", FILE_READ_DATA, 0, 0,
                               OPEN_EXISTING, 0, 0);
    if (first == INVALID_HANDLE_VALUE) return 1;
    HANDLE second = CreateFileA("C:\\notes.txt", FILE_WRITE_DATA,
                                FILE_SHARE_READ + FILE_SHARE_WRITE, 0,
                                OPEN_EXISTING, 0, 0);
    if (second != INVALID_HANDLE_VALUE) return 2;
    if (GetLastError() != ERROR_SHARING_VIOLATION) return 3;
    if (!CloseHandle(first)) return 4;
    return 0;
}
