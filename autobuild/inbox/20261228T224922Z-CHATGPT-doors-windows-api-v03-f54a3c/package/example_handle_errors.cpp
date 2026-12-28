typedef unsigned int DWORD;
typedef long long HANDLE;
static const HANDLE INVALID_HANDLE_VALUE = -1;
static const DWORD CREATE_NEW = 1;
static const DWORD ERROR_FILE_EXISTS = 80;
HANDLE CreateFileA(const char *path, DWORD access, DWORD share, void *security,
                   DWORD disposition, DWORD flags, HANDLE templateFile);
int CloseHandle(HANDLE handle);
DWORD GetLastError();

int main() {
    HANDLE h = CreateFileA("C:\\new.txt", 0, 0, 0, CREATE_NEW, 0, 0);
    if (h == INVALID_HANDLE_VALUE) return 1;
    if (!CloseHandle(h)) return 2;
    h = CreateFileA("C:\\new.txt", 0, 0, 0, CREATE_NEW, 0, 0);
    if (h != INVALID_HANDLE_VALUE) return 3;
    if (GetLastError() != ERROR_FILE_EXISTS) return 4;
    return 0;
}
