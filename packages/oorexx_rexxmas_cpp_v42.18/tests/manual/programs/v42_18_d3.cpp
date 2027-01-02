// C-flavoured C++: unions, bit fields, varargs, function tables, goto, static, macros, enums, printf
#include <cassert>
#include <cerrno>
#include <climits>
#include <cstdarg>
#include <cstddef>
#include <cstdint>
#include <cstdio>
#include <cstdlib>
#include <cstring>
#define COUNT(a) (sizeof(a) / sizeof *(a))
#define STR_(x) #x
#define STR(x) STR_(x)
#define CAT(a, b) a##b
#define OPS X(ADD, +) X(SUB, -) X(MUL, *)
enum Op {
#define X(n, o) OP_##n,
  OPS
#undef X
  OP_MAX };
static const char* const names[] = {
#define X(n, o) #n,
  OPS
#undef X
};
#define X(n, o) static long CAT(do_, n)(long a, long b) { return a o b; }
OPS
#undef X
typedef long (*op_fn)(long, long); static op_fn table[OP_MAX] = {do_ADD, do_SUB, do_MUL};
struct Header { unsigned version : 4, flags : 3; unsigned : 0; unsigned short len; uint8_t body[1]; };
union Word { uint32_t w; uint8_t b[4]; struct { uint16_t lo, hi; } h; };
struct Stack { long* data; size_t n, cap; }; static void push(Stack* s, long v) { if (s->n == s->cap) { s->cap = s->cap ? 2 * s->cap : 4; long* p = (long*)realloc(s->data, s->cap * sizeof *p); if (!p) abort(); s->data = p; } s->data[s->n++] = v; } static long pop(Stack* s) { assert(s->n); return s->data[--s->n]; }
static int fmt(char* out, size_t n, const char* f, ...) { va_list ap; va_start(ap, f); int r = vsnprintf(out, n, f, ap); va_end(ap); return r; } static long sum(int n, ...) { va_list ap; va_start(ap, n); long t = 0; while (n--) t += va_arg(ap, int); va_end(ap); return t; }
static int rpn(const char* src, long* out) { Stack s = {0, 0, 0}; char buf[64]; int rc = -1; strncpy(buf, src, sizeof buf - 1); buf[sizeof buf - 1] = 0; for (char* t = strtok(buf, " "); t; t = strtok(NULL, " ")) { char* end; errno = 0; long v = strtol(t, &end, 0); if (end != t && !*end) { if (errno == ERANGE) goto done; push(&s, v); continue; } for (size_t i = 0; i < COUNT(names); ++i) if (!strcmp(t, names[i])) { if (s.n < 2) goto done; long b = pop(&s), a = pop(&s); push(&s, table[i](a, b)); goto next; } goto done; next:; } if (s.n == 1) { *out = pop(&s); rc = 0; } done: free(s.data); return rc; }
static int cmp(const void* a, const void* b) { int x = *(const int*)a, y = *(const int*)b; return (x > y) - (x < y); } static unsigned next_id(void) { static unsigned id = 7; return id += 3; } static uint32_t crc(const void* p, size_t n) { const unsigned char* s = static_cast<const unsigned char*>(p); uint32_t c = ~0u; while (n--) { c ^= *s++; for (int k = 8; k--;) c = c & 1 ? c >> 1 ^ 0xEDB88320u : c >> 1; } return ~c; }
int main(void) {
  printf("%s %d %zu %s\n", STR(OP_MAX) "!", OP_MAX, COUNT(table), names[OP_MUL]); long r = 0; const char* ex[] = {"1 2 ADD 0x10 MUL", "5 1 SUB SUB", "010 2 SUB", "99999999999999999999 1 ADD", "4 x"}; for (size_t i = 0; i < COUNT(ex); i++) { int rc = rpn(ex[i], &r); printf("%d:%ld ", rc, rc ? -1L : r); } putchar('\n');
  Word w; w.w = 0x11223344u; printf("%02x%02x\n", w.w >> 24, w.w & 0xff); Header h = {5, 6, 300, {1}}; h.version += 12; h.flags <<= 1; printf("%u %u %u %zu %zu\n", h.version, h.flags, h.len, sizeof h, offsetof(Header, len)); char b[16]; int n = fmt(b, sizeof b, "%-6s|%+05d|%#x", "ab", 42, 255); printf("[%s] %d %zu\n", b, n, strlen(b)); printf("%ld %u%u%u\n", sum(4, 1, -2, 3, 40), next_id(), 0u, 0u); printf("%u\n", next_id());
  int a[] = {42, -7, 0, 99, 13}; qsort(a, COUNT(a), sizeof a[0], cmp); for (int* p = a; p < a + COUNT(a); ++p) printf("%d%s", *p, p - a == 4 ? "\n" : ","); int key = 13; int* f = (int*)bsearch(&key, a, COUNT(a), sizeof *a, cmp); printf("%td %08x\n", f - a, crc("123456789", 9)); char m[8]; memset(m, '.', sizeof m); memcpy(m + 2, "xyz", 3); m[7] = '\0'; memmove(m + 1, m + 2, 3); puts(m); printf("%5.2f|%-8.3e|%g|%c%%|%5s|%.2s|%lld|%hhd\n", 3.14159, 12345.678, 1e-5, 'c', "r", "long", LLONG_MIN, (signed char)200);
  int grid[3][4] = {{1, 2}, {5, 6}, {}}; int (*row)[4] = grid; int t = 0; for (size_t i = 0; i < 3; ++i) for (size_t j = 0; j < 4; ++j) t += row[i][j] << j; printf("%d %d\n", t, *(*(grid + 1) + 1)); unsigned x = 1; switch (x) { case 0: puts("0"); case 1: printf("1"); case 2: printf("2"); break; default: puts("d"); } do { x *= 3; if (x == 9) continue; } while (x < 50); printf(" %u %d %d\n", x, ~x < 0, -1 < 0u); return 0; }
