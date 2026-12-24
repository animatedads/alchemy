// expect NSInvalidArgumentException 7
#import <Foundation/Foundation.h>
@interface A : NSObject
@property (copy) NSMutableArray *list; @end
@implementation A
@end
int main() { @autoreleasepool { A *a = [A new]; a.list = [NSMutableArray array]; [a.list addObject:@1]; } return 0; }
