#import <Foundation/Foundation.h>
@interface A : NSObject { NSString *t; NSMutableArray *l; } @end
@implementation A
- (id)init { if ((self = [super init])) l = [NSMutableArray new]; return self; }
- (NSMutableArray *)raw { return l; }
- (void)dealloc { [t release]; [l release]; [super dealloc]; }
@end
int main(void) { NSAutoreleasePool *p = [NSAutoreleasePool new];
 A *a = [A new]; NSMutableString *s = [[NSMutableString alloc] initWithString:@"x"]; [a setValue:s forKey:@"t"]; [s release];
 s = [[NSMutableString alloc] initWithString:@"y"]; [a setValue:s forKey:@"t"]; [s release]; printf("%s\n", [[a valueForKey:@"t"] UTF8String]);
 NSMutableArray *r = [a raw]; [[a mutableArrayValueForKey:@"l"] addObject:@"q"]; printf("%d %d\n", (int)[r count], r == [a raw]);
 [a release]; [p release]; return 0; }
