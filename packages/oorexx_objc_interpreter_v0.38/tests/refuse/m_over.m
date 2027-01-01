// expect OUT_OF_BOUNDS 4
#import <Foundation/Foundation.h>
int main() { int *p = malloc(2 * sizeof(int));
p[2] = 1; free(p); return 0; }
