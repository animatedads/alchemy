#import <Foundation/Foundation.h>
#define N 3
typedef struct { double m[N][N]; } Mat;
static Mat mul(Mat a, Mat b) { Mat r; for (int i = 0; i < N; i++) for (int j = 0; j < N; j++) { r.m[i][j] = 0; for (int k = 0; k < N; k++) r.m[i][j] += a.m[i][k] * b.m[k][j]; } return r; }
static void show(const Mat *m) { for (int i = 0; i < N; i++) { for (int j = 0; j < N; j++) printf("%6.1f", m->m[i][j]); putchar('\n'); } }
int main() { Mat a = {{{1, 2, 0}, {0, 1, 0}, {3, 0, 1}}}, i = {{{1, 0, 0}, {0, 1, 0}, {0, 0, 1}}}; Mat p = i; for (int n = 0; n < 5; n++) p = mul(p, a); show(&p); int (*f)(const char *) = puts; f("ok"); return 0; }