#import <Foundation/Foundation.h>
@interface Tk : NSObject { @public NSString *text; } @end
@implementation Tk - (void)dealloc { printf("tk %s\n", text.UTF8String); } @end
@interface P : NSObject { NSArray *_t; NSUInteger _at; } - (id)init; - (void)parse; @end
@implementation P
- (id)init { self = [super init]; NSMutableArray *a = [NSMutableArray new]; for (int i = 0; i < 2; i++) { Tk *t = [Tk new]; t->text = [NSString stringWithFormat:@"t%d", i]; [a addObject:t]; } _t = [a copy]; return self; }
- (Tk *)next { return _t[_at++]; }
- (void)parse { Tk *t = [self next]; if ([self next]->text) [NSException raise:@"U" format:@"no %@", t->text]; }
- (void)dealloc { printf("p gone\n"); }
@end
int main(void) { @autoreleasepool { @try { [[[P alloc] init] parse]; } @catch (NSException *e) { printf("%s\n", e.reason.UTF8String); }
 @try { P *p = [[P alloc] init]; [p parse]; } @catch (NSException *e) { printf("%s\n", e.reason.UTF8String); } printf("end\n"); } return 0; }
