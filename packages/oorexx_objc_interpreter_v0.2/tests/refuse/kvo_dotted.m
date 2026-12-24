// expect NOT_HERE 7
#import <Foundation/Foundation.h>
@interface A : NSObject @property (strong) A *other; @property int n; @property (readonly) int sum; @end
@implementation A - (int)sum { return self.n + self.other.n; }
+ (NSSet *)keyPathsForValuesAffectingSum { return [NSSet setWithObjects:@"n", @"other.n", nil]; } @end
int main() { @autoreleasepool { A *a = [A new]; NSObject *w = [NSObject new];
  [a addObserver:w forKeyPath:@"sum" options:0 context:NULL]; } return 0; }
