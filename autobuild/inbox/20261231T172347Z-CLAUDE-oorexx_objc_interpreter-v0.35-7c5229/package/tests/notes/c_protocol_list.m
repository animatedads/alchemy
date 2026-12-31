// expect PROTOCOL_LIST 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>

int main(void) { @autoreleasepool {
unsigned n; Protocol * __unsafe_unretained *l = objc_copyProtocolList(&n); free(l);
} return 0; }
