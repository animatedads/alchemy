// expect UNINITIALIZED 4
#import <Foundation/Foundation.h>
int main() { int *p = malloc(8);
printf("%d", p[1]); free(p); return 0; }
