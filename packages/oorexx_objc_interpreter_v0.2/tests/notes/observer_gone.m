// expect OBSERVER_GONE 8
#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface W : NSObject @end
@implementation W - (void)got:(NSNotification *)n { } @end
int main() { @autoreleasepool { { W *w = [W new]; [[NSNotificationCenter defaultCenter] addObserver:w selector:@selector(got:) name:@"X" object:nil]; }
  { int nothing = 0; }
  [[NSNotificationCenter defaultCenter] postNotificationName:@"X" object:nil]; } return 0; }
