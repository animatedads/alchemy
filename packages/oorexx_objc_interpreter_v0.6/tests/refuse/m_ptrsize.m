// expect OUT_OF_BOUNDS 4
#import <Foundation/Foundation.h>
typedef struct { long a, b; } S;
int main() { S *p = malloc(sizeof(p));
p->b = 1; free(p); return 0; }
