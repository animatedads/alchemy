#ifndef GRID_H
#define GRID_H
#include <stdbool.h>
#include <stddef.h>
#include <stdint.h>
typedef struct point { int x, y; } point_t;
typedef struct grid { int w, h; uint8_t *cells; } grid_t;
typedef bool (*passable_fn)(uint8_t cell, void *info);
#define GRID_AT(g, X, Y) ((g)->cells[(Y) * (g)->w + (X)])
grid_t *grid_new(int w, int h, const char *text);
void grid_free(grid_t *g);
/* shortest way, breadth first; returns its length or -1, out has room for max points */
int grid_path(const grid_t *g, point_t a, point_t b, passable_fn ok, void *info, point_t *out, int max);
bool grid_sees(const grid_t *g, point_t a, point_t b);
static inline bool point_same(point_t a, point_t b) { return a.x == b.x && a.y == b.y; }
#endif
