// expect NOTHING
#import <Foundation/Foundation.h>
int main() { int *p = calloc(4, 4); p = realloc(p, 32); p[0]++;
free(p); return 0; }
