// expect DOUBLE_FREE 5
#import <Foundation/Foundation.h>
int main() { int *p = malloc(4);
free(p);
free(p); return 0; }
