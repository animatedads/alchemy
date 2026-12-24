#import <Foundation/Foundation.h>
@interface A : NSObject
@property (copy) void (^go)(int);
@property int x;
@end
@implementation A
- (void)set { __weak typeof(self) w = self; self.go = ^(int n) { __strong typeof(w) s = w; s.x += n; }; }
@end
int main() { @autoreleasepool { A *a = [A new]; [a set]; a.go(4); printf("%d " "x" "\n", a.x);
 NSString *s = @"a" @"b"; NSLog(@"%@ %@", s, a.go != nil ? @"yes" : @"no"); 
 id o = [NSObject new]; if ([o isEqual:o]) { NSLog(@"%@", @{@"k": @[@1, @"two words"], @"j": @2.5}); } NSLog(@"%@", nil); } return 0; }
