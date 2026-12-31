#import <Foundation/Foundation.h>
@interface Log:NSProxy{ id t; } +(id)on:(id)o; @end
@implementation Log +(id)on:(id)o{ Log*l=[Log alloc]; l->t=o; return l; } -(NSMethodSignature*)methodSignatureForSelector:(SEL)s{ return [t methodSignatureForSelector:s]; } -(void)forwardInvocation:(NSInvocation*)i{ printf("[%s]",sel_getName(i.selector)); [i invokeWithTarget:t]; } @end
int main(){ @autoreleasepool{ NSMutableArray*a=[Log on:[NSMutableArray array]]; [a addObject:@"x"]; [a addObject:@"y"]; printf(" %lu\n",(unsigned long)[a count]); } return 0; }
