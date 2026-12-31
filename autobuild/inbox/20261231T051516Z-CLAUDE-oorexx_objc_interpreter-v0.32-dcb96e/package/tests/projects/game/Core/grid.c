#include "grid.h"
#include <stdlib.h>
#include <string.h>
#include <assert.h>
grid_t *grid_new(int w, int h, const char *text) { grid_t *g = malloc(sizeof *g); assert(strlen(text) == (size_t)(w * h)); *g = (grid_t){ .w = w, .h = h, .cells = malloc((size_t)w * h) }; memcpy(g->cells, text, (size_t)w * h); return g; }
void grid_free(grid_t *g) { if (g) free(g->cells); free(g); }
int grid_path(const grid_t *g, point_t a, point_t b, passable_fn ok, void *info, point_t *out, int max)
{
    static const int dx[] = { 1, 0, -1, 0 }, dy[] = { 0, 1, 0, -1 };
    int n = g->w * g->h, *from = malloc(n * sizeof(int)), *queue = calloc(n, sizeof(int)), head = 0, tail = 0, len = -1;
    for (int i = 0; i < n; i++) from[i] = -1;
    queue[tail++] = a.y * g->w + a.x; from[queue[0]] = queue[0];
    while (head < tail) {
        int c = queue[head++], x = c % g->w, y = c / g->w;
        if (x == b.x && y == b.y) { len = 0; for (int p = c; from[p] != p; p = from[p]) len++; int k = len; for (int p = c; from[p] != p; p = from[p]) if (--k < max) out[k] = (point_t){ p % g->w, p / g->w }; break; }
        for (int d = 0; d < 4; d++) { int nx = x + dx[d], ny = y + dy[d]; if (nx < 0 || ny < 0 || nx >= g->w || ny >= g->h) continue; int m = ny * g->w + nx; if (from[m] < 0 && ok(g->cells[m], info)) { from[m] = c; queue[tail++] = m; } }
    }
    free(from); free(queue); return len;
}
bool grid_sees(const grid_t *g, point_t a, point_t b) { int dx = abs(b.x - a.x), sx = a.x < b.x ? 1 : -1, dy = -abs(b.y - a.y), sy = a.y < b.y ? 1 : -1, err = dx + dy; for (;;) { if (point_same(a, b)) return true; if (GRID_AT(g, a.x, a.y) == '#') return false; int e2 = 2 * err; if (e2 >= dy) { err += dy; a.x += sx; } if (e2 <= dx) { err += dx; a.y += sy; } } }
