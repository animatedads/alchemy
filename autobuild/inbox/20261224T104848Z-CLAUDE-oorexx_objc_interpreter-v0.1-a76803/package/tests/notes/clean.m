// expect NOTHING 0
#import <Foundation/Foundation.h>
@interface V : NSObject
@property (copy) void (^done)(void); @property int n;
@end
@implementation V
@end
int main() { @autoreleasepool { V *v = [V new]; __weak V *w = v; v.done = ^{ w.n++; }; v.done(); NSLog(@"%d %lu", v.n, (unsigned long)@[@1].count); } return 0; }
