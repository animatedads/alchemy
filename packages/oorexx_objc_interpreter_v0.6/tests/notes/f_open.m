// expect FILE_OPEN 3
#import <Foundation/Foundation.h>
int main() { FILE *f = fopen("/tmp/a", "w"); fputs("x", f); return 0; }
