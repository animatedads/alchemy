#import <Foundation/Foundation.h>
#include <stdbool.h>
#include <stdio.h>
#include <string.h>
// sudoku with bit masks, game of life, matrix with C99 VLAs, permutations, n queens
static int grid[9][9], steps; static unsigned rows[9], cols[9], boxes[9];
static bool place(int r, int c, int v, bool on) { unsigned m = 1u << v; if (on) { if ((rows[r] | cols[c] | boxes[r / 3 * 3 + c / 3]) & m) return false; rows[r] |= m; cols[c] |= m; boxes[r / 3 * 3 + c / 3] |= m; grid[r][c] = v; } else { rows[r] &= ~m; cols[c] &= ~m; boxes[r / 3 * 3 + c / 3] &= ~m; grid[r][c] = 0; } return true; }
static bool solve(void) { steps++; int br = -1, bc = 0, bn = 10; for (int r = 0; r < 9; r++) for (int c = 0; c < 9; c++) if (!grid[r][c]) { unsigned used = rows[r] | cols[c] | boxes[r / 3 * 3 + c / 3]; int n = 9 - __builtin_popcount(used & 0x3fe); if (n < bn) { bn = n; br = r; bc = c; if (n <= 1) goto found; } } if (br < 0) return true;
found: for (int v = 1; v <= 9; v++) if (place(br, bc, v, true)) { if (solve()) return true; place(br, bc, v, false); } return false; }
static void mul(int n, int m, int k, double a[n][m], double b[m][k], double c[n][k]) { for (int i = 0; i < n; i++) for (int j = 0; j < k; j++) { c[i][j] = 0; for (int x = 0; x < m; x++) c[i][j] += a[i][x] * b[x][j]; } }
static int queens(int n, unsigned c, unsigned l, unsigned r) { if (c == (1u << n) - 1) return 1; int s = 0; for (unsigned f = ~(c | l | r) & ((1u << n) - 1); f; f &= f - 1) { unsigned b = f & -f; s += queens(n, c | b, (l | b) << 1, (r | b) >> 1); } return s; }
enum { W = 8, H = 6 }; typedef unsigned char Board[H][W];
static void life(Board *b) { Board n; memcpy(n, *b, sizeof n); for (int y = 0; y < H; y++) for (int x = 0; x < W; x++) { int s = 0; for (int dy = -1; dy <= 1; dy++) for (int dx = -1; dx <= 1; dx++) if (dy || dx) s += (*b)[(y + dy + H) % H][(x + dx + W) % W]; n[y][x] = s == 3 || (s == 2 && (*b)[y][x]); } memcpy(*b, n, sizeof n); }
@interface NSArray (Perm) - (void)permute:(void (^)(NSArray *, BOOL *))b; @end
@implementation NSArray (Perm) - (void)permute:(void (^)(NSArray *, BOOL *))b { NSMutableArray *a = [self mutableCopy]; __block BOOL stop = NO; __block __weak void (^weak)(NSUInteger); void (^rec)(NSUInteger); weak = rec = ^(NSUInteger k) { if (stop) return; if (k == a.count) { b([a copy], &stop); return; } for (NSUInteger i = k; i < a.count; i++) { [a exchangeObjectAtIndex:k withObjectAtIndex:i]; weak(k + 1); [a exchangeObjectAtIndex:k withObjectAtIndex:i]; } }; rec(0); } @end
int main(void) { @autoreleasepool {
  const char *p = "530070000600195000098000060800060003400803001700020006060000280000419005000080079"; for (int i = 0; i < 81; i++) if (p[i] != '0') place(i / 9, i % 9, p[i] - '0', true); printf("%s\n", solve() ? "solved" : "no"); for (int r = 0; r < 9; r += 4) { for (int c = 0; c < 9; c++) putchar('0' + grid[r][c]); putchar('\n'); } printf("%d\n", steps);
  int n = 2; double a[2][3] = { { 1, 2, 3 }, { 4, 5, 6 } }, b[3][2] = { { 1 }, { 0, 1 }, { .5, .5 } }, c[n][n]; mul(2, 3, 2, a, b, c); printf("%g %g %g %g %zu\n", c[0][0], c[0][1], c[1][0], c[1][1], sizeof c); printf("%d\n", queens(6, 0, 0, 0));
  Board g = { { 0, 1 }, { 0, 0, 1 }, { 1, 1, 1 } }; for (int i = 0; i < 4; i++) life(&g); for (int y = 0; y < H; y++) { char line[W + 1]; for (int x = 0; x < W; x++) line[x] = ".#"[g[y][x]]; line[W] = 0; puts(line); }
  __block int k = 0; [@[ @"a", @"b", @"c" ] permute:^(NSArray *q, BOOL *s) { printf("%s ", [q componentsJoinedByString:@""].UTF8String); *s = ++k == 5; }]; printf("%d\n", k);
} return 0; }
