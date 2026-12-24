// expect OUT_OF_BOUNDS 4
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
int main() { char b[4]; strcpy(b, "long"); return 0; }
