// expect NOTHING 0
#import <Foundation/Foundation.h>
@interface A : NSObject { int _w; } @end
@implementation A
- (int)getV { return 7; } - (BOOL)isUp { return YES; }
@end
int main() { @autoreleasepool { A *a = [A new]; if ([[a valueForKey:@"v"] intValue] != 7 || ![[a valueForKey:@"up"] boolValue] || [[a valueForKey:@"w"] intValue] != 0) [NSException raise:@"Wrong" format:@"kvc"]; } return 0; }
