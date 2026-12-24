// expect MEMORY_LEAK 3
#import <Foundation/Foundation.h>
int main() { int *p = malloc(4);
*p = 1; return 0; }
