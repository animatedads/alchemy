#import <dispatch/dispatch.h>
#import <Foundation/Foundation.h>
@interface Reg : NSObject @property (nonatomic,strong,readonly) NSMutableArray *items; + (instancetype)shared; - (void)log:(NSString *)s; @end
@implementation Reg
+ (instancetype)shared { static Reg *r; static dispatch_once_t t; dispatch_once(&t,^{ r=[[self alloc] init]; }); return r; }
- (instancetype)init { self=[super init]; if(self) _items=[NSMutableArray array]; return self; }
- (void)log:(NSString *)s { @synchronized(self) { [self.items addObject:s]; } }
@end
int main(int argc, const char *argv[]) { @autoreleasepool {
printf("%d\n",[Reg shared]==[Reg shared]); [[Reg shared] log:@"x"]; [[Reg shared] log:@"y"]; printf("%s\n",[[[Reg shared].items componentsJoinedByString:@"/"] UTF8String]);
} return 0; }
