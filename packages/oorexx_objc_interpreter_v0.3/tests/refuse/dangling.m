// expect DANGLING 4
#import <Foundation/Foundation.h>
int *f(void) { int x = 5; int *p = &x; return p; }
int main() { printf("%d\n", *f()); return 0; }
