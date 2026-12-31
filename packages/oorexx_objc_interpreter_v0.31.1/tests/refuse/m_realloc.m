// expect USE_AFTER_FREE 5
#import <Foundation/Foundation.h>
int main() { int *p = malloc(4); *p = 1;
int *q = realloc(p, 400);
return *p; }
