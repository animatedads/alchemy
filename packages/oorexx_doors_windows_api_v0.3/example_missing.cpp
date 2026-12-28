typedef unsigned int DWORD;
static const DWORD INVALID_FILE_ATTRIBUTES = 4294967295;
static const DWORD ERROR_FILE_NOT_FOUND = 2;

DWORD GetFileAttributesA(const char *path);
DWORD GetLastError();

int main() {
    DWORD attrs = GetFileAttributesA("C:\\not-here.txt");
    DWORD error = GetLastError();
    return attrs == INVALID_FILE_ATTRIBUTES &&
           error == ERROR_FILE_NOT_FOUND ? 0 : 1;
}
