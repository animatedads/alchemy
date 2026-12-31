#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface A:NSObject -(void)hi; @end
@implementation A -(void)hi{ puts("A hi"); } @end
@interface B:NSObject @end
@implementation B{ A*a; } -(id)init{ self=[super init]; a=[A new]; return self; } -(id)forwardingTargetForSelector:(SEL)s{ return sel_isEqual(s,@selector(hi))?a:[super forwardingTargetForSelector:s]; } @end
int main(){ @autoreleasepool{ [(id)[B new] hi]; @try{ [(id)[B new] performSelector:NSSelectorFromString(@"nope")]; }@catch(NSException*e){ printf("%s\n",[e.name UTF8String]); } } return 0; }
