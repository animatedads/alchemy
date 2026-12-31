/* a template: T and N are set by who includes it */
#define CAT_(a, b) a##b
#define CAT(a, b) CAT_(a, b)
typedef struct { T *at; int n, room; } CAT(N, List);
static void CAT(N, Push)(CAT(N, List) *l, T x) { if (l->n == l->room) l->at = realloc(l->at, (size_t)(l->room = l->room ? l->room * 2 : 2) * sizeof(T)); l->at[l->n++] = x; }
static T CAT(N, Sum)(const CAT(N, List) *l) { T s = 0; for (int i = 0; i < l->n; i++) s += l->at[i]; return s; }
#undef T
#undef N
