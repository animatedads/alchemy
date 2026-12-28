typedef unsigned int DWORD;
static const DWORD INVALID_FILE_ATTRIBUTES = 4294967295;
static const DWORD ERROR_PATH_NOT_FOUND = 3;
DWORD GetFileAttributesA(const char *path);
DWORD GetLastError();

int main() {
    DWORD attrs = GetFileAttributesA("C:\\not-a-directory\\file.txt");
    if (attrs == INVALID_FILE_ATTRIBUTES && GetLastError() == ERROR_PATH_NOT_FOUND)
        return 0;
    return 1;
}
