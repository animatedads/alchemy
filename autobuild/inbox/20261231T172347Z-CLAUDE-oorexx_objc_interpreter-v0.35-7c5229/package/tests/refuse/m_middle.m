// expect BAD_FREE 4
#import <Foundation/Foundation.h>
int main() { int *p = malloc(8);
free(p + 1); return 0; }
