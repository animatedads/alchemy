#pragma once
struct pt { int x, y; };
extern const char *const greeting;
static inline int area(struct pt p) { return p.x * p.y; }
#ifdef __cplusplus
extern "C" {
#endif
int cube(int);
#ifdef __cplusplus
}
#endif
