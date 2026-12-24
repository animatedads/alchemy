// expect BAD_FREE 4
#import <Foundation/Foundation.h>
int main() { int x = 1; int *p = &x;
free(p); return 0; }
