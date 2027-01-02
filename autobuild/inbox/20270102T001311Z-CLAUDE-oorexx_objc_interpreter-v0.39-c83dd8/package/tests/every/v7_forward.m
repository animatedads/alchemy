#import <Foundation/Foundation.h>
@interface Real:NSObject -(int)twice:(int)x; -(NSString*)name; @end
@implementation Real -(int)twice:(int)x{ return 2*x; } -(NSString*)name{ return @"real"; } @end
@interface Fake:NSObject{ Real *r; } @end
@interface Fake(Hush) -(int)twice:(int)x; -(NSString*)name; @end
@implementation Fake -(id)init{ if((self=[super init])) r=[Real new]; return self; }
-(NSMethodSignature*)methodSignatureForSelector:(SEL)s{ return [r methodSignatureForSelector:s]; }
-(void)forwardInvocation:(NSInvocation*)inv{ printf("fwd %s\n",[NSStringFromSelector(inv.selector) UTF8String]); [inv invokeWithTarget:r]; } @end
int main(){ @autoreleasepool{ Fake *f=[Fake new]; printf("%d\n",[f twice:21]); printf("%s\n",[[f name] UTF8String]); } return 0; }
