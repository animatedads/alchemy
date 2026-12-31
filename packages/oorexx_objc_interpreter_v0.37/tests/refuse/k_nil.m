// expect NSInvalidArgumentException 4
#import <Foundation/Foundation.h>
@interface A : NSObject @property int n; @end @implementation A @end int main() { @autoreleasepool { A *a = [A new];
[a setValue:nil forKey:@"n"]; } return 0; }
