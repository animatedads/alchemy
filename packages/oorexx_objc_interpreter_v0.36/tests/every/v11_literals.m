#include <stdio.h>
#include <string.h>
#include <stdlib.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <limits.h>
#include <wchar.h>
int main(void) { printf("%d %d %d %d\n", 0x1F, 017, 0b1011, '\101'); printf("%s|\n", "a\tb\x41" "B\u00e9\"\\\a" + 0); printf("%g %g %g\n", 0x1.8p3, 1e-3, .5); printf("%d\n", 'ab'); printf("%zu %zu\n", sizeof 'a', sizeof "abc"); const wchar_t *w = L"h\u00e9"; printf("%zu %d\n", wcslen(w), (int)w[1]); printf("%zu %zu\n", sizeof 1u, sizeof 4294967296); printf("%llu\n", 18446744073709551615ULL); char s[] = "a\0b"; printf("%zu %zu\n", sizeof s, strlen(s)); printf("%s\n", u8"\u20ac"); return 0; }
