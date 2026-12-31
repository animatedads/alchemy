#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static NSString*desc(id self,SEL _cmd){ return [NSString stringWithFormat:@"dyn %s",class_getName([self class])]; }
@interface W:NSObject @end @implementation W -(NSString*)who{ return @"W"; } @end
@interface W(P) -(NSString*)who; @end
int main(){ @autoreleasepool{ Class c=objc_allocateClassPair([W class],"Made",0); class_addMethod(c,@selector(who),(IMP)desc,"@@:"); class_addMethod(c,NSSelectorFromString(@"dbl:"),imp_implementationWithBlock(^int(id s,int x){ return x*2; }),"i@:i"); objc_registerClassPair(c); id o=[c new]; puts([[o who] UTF8String]); int(*f)(id,SEL,int)=(void*)[o methodForSelector:NSSelectorFromString(@"dbl:")]; printf("%d %d %d\n",f(o,NSSelectorFromString(@"dbl:"),8),[o isKindOfClass:[W class]],NSClassFromString(@"Made")==c); W*w=[W new]; object_setClass(w,c); puts([[w who] UTF8String]); } return 0; }
