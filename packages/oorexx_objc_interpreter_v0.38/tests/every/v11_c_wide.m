#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <stdint.h>
#include <stddef.h>
#include <stdarg.h>
#include <stdbool.h>
#include <ctype.h>
#include <wchar.h>
static size_t enc(uint32_t c, char *o) { if (c < 0x80) return o[0] = (char)c, 1; if (c < 0x800) return o[0] = (char)(0xC0 | c >> 6), o[1] = (char)(0x80 | (c & 63)), 2; return o[0] = (char)(0xE0 | c >> 12), o[1] = (char)(0x80 | (c >> 6 & 63)), o[2] = (char)(0x80 | (c & 63)), 3; }
int main(void) { const wchar_t *w = L"na\u00efve \u20ac"; char b[32], *p = b; for (const wchar_t *q = w; *q; q++) p += enc(*q, p); *p = 0; printf("%s %zu %zu\n", b, wcslen(w), strlen(b)); static const unsigned char tab[256] = { ['a' ... 'f'] = 1, ['0' ... '9'] = 2, ['_'] = 4 }; int s = 0; for (const char *q = "a_9z"; *q; ++q) s = s * 10 + tab[(unsigned char)*q]; printf("%d\n", s); wchar_t a[] = L"xyz"; a[1] = L'Q'; printf("%d %zu\n", a[1], sizeof a); return 0; }
