// expect NOTHING 0
#import <Foundation/Foundation.h>
#include <string.h>
#include <ctype.h>
#include <stdlib.h>
struct node { int v; struct node *next; }; typedef struct { char name[16]; unsigned flags : 4; float f; } Rec;
static struct node *push(struct node *h, int v) { struct node *n = malloc(sizeof *n); if (!n) return h; n->v = v; n->next = h; return n; }
static int cmp(const void *a, const void *b) { int x = *(const int *)a, y = *(const int *)b; return (x > y) - (x < y); }
static unsigned hash(const char *s) { unsigned h = 2166136261u; while (*s) { h ^= (unsigned char)*s++; h *= 16777619u; } return h; }
static char *dup2(const char *s) { size_t n = strlen(s) + 1; char *d = malloc(n); if (d) memcpy(d, s, n); return d; }
int main(int argc, char **argv) { @autoreleasepool {
 struct node *h = NULL; for (int i = 0; i < 4; i++) h = push(h, i); for (struct node *n = h, *t; n; n = t) { t = n->next; printf("%d", n->v); free(n); } printf("\n");
 int a[] = {3, 1, 2}; qsort(a, sizeof a / sizeof a[0], sizeof *a, cmp); for (const int *p = a, *e = a + 3; p < e; ++p) printf("%d", *p); printf("\n"); printf("%u\n", hash("abc"));
 char buf[32]; int n = snprintf(buf, sizeof buf, "%s-%03d", "id", 7); printf("%s %d\n", buf, n); char *d = dup2(buf), *q = d; for (char *c = d; *c; c++) if (isalpha((unsigned char)*c)) *q++ = (char)toupper((unsigned char)*c); *q = '\0'; printf("%s\n", d); free(d);
 Rec r = {0}; strncpy(r.name, "record", sizeof r.name - 1); r.flags = 5; r.flags |= 2; r.f = 0.5f; Rec s = r; printf("%s %u %.1f %d\n", s.name, s.flags, s.f, memcmp(s.name, r.name, 6)); 
 int c, k = 0; const char *in = "a,b,,c"; char *copy = dup2(in), *save = NULL; for (char *t = strtok_r(copy, ",", &save); t; t = strtok_r(NULL, ",", &save)) k++; free(copy); printf("%d\n", k); while ((c = *in++) != '\0') if (c == ',') continue; else k += c - 'a'; printf("%d\n", k);
 uint32_t w = 0x12345678; uint8_t by[4] = {(uint8_t)(w >> 24), (uint8_t)(w >> 16), (uint8_t)(w >> 8), (uint8_t)w}; w = ((uint32_t)by[0] << 24) | ((uint32_t)by[1] << 16) | ((uint32_t)by[2] << 8) | by[3]; printf("%08x\n", w); char *end; long v = strtol("42x", &end, 10); printf("%ld %s\n", v, end); int m[2][3] = {{1, 2, 3}, {4, 5, 6}}, sum = 0; for (size_t i = 0; i < 2; i++) for (size_t j = 0; j < 3; j++) sum += m[i][j]; printf("%d\n", sum); do { sum--; } while (sum > 10); printf("%d\n", sum); NSUInteger cnt = 3; for (int i = 0; i < cnt; i++) sum += i; int len = (int)strlen(buf); if (len > cnt) sum++; printf("%d\n", sum);
 } return 0; }
