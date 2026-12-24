// expect ARC_FORBIDS 3 arc
#import <Foundation/Foundation.h>
int main() { NSObject *a = [NSObject new]; [a release]; return 0; }
