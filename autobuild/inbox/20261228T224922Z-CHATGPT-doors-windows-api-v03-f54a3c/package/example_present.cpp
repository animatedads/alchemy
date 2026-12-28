typedef unsigned int DWORD;
static const DWORD FILE_ATTRIBUTE_ARCHIVE = 32;

DWORD GetFileAttributesA(const char *path);
DWORD GetLastError();
void SetLastError(DWORD error);

int main() {
    SetLastError(123);
    DWORD attrs = GetFileAttributesA("C:\\notes.txt");
    DWORD error = GetLastError();
    if (attrs == FILE_ATTRIBUTE_ARCHIVE && error == 123)
        return 0;
    return 1;
}
