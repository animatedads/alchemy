// expect USE_AFTER_FREE 4
#import <Foundation/Foundation.h>
int main() { FILE *f = fopen("/tmp/a", "w"); fclose(f);
fputs("x", f); return 0; }
