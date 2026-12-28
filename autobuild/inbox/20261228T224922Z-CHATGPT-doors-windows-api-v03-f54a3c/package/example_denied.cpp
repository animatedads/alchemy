typedef unsigned int DWORD;
static const DWORD INVALID_FILE_ATTRIBUTES = 4294967295;
static const DWORD ERROR_ACCESS_DENIED = 5;
DWORD GetFileAttributesA(const char *path);
DWORD GetLastError();

int main() {
    DWORD attrs = GetFileAttributesA("C:\\secret.txt");
    if (attrs == INVALID_FILE_ATTRIBUTES && GetLastError() == ERROR_ACCESS_DENIED)
        return 0;
    return 1;
}
