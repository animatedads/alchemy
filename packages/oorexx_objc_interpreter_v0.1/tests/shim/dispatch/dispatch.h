typedef long dispatch_once_t;
static inline void dispatch_once(dispatch_once_t *t, void (^b)(void)) { if (!*t) { *t = 1; b(); } }
