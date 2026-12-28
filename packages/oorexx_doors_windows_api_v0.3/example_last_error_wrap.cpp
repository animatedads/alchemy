typedef unsigned int DWORD;
static const DWORD MAX_DWORD = 4294967295;
void SetLastError(DWORD error);
DWORD GetLastError();

int main() {
    SetLastError(-1);
    if (GetLastError() == MAX_DWORD)
        return 0;
    return 1;
}
