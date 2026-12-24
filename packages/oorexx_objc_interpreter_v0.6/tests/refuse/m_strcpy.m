// expect OUT_OF_BOUNDS 4
#import <Foundation/Foundation.h>
int main() { char *p = malloc(3);
strcpy(p, "abc"); return 0; }
