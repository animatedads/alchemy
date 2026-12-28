#include <windows.h>

int main(void) {
    SetLastError(-1);
    if (GetLastError() == 4294967295U)
        return 0;
    return 1;
}
