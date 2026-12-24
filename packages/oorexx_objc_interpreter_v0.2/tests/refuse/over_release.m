// expect OVER_RELEASE 3
#import <Foundation/Foundation.h>
int main() { NSObject *a = [NSObject new]; [a release]; [a release]; return 0; }
