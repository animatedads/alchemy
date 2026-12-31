#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject{ int _z; } @property int q; -(void)alpha; -(int)beta:(int)x; @end
@implementation T -(void)alpha{ puts("alpha"); } -(int)beta:(int)x{ return x+1; } @end
static int gamma2(id self,SEL _cmd,int x){ return x*3; }
int main(){ @autoreleasepool{ Class c=[T class]; printf("%s %s %d\n",class_getName(c),class_getName(class_getSuperclass(c)),class_respondsToSelector(c,@selector(alpha))); class_addMethod(c,NSSelectorFromString(@"gamma:"),(IMP)gamma2,"i@:i"); T*t=[T new]; int(*f)(id,SEL,int)=(int(*)(id,SEL,int))[t methodForSelector:NSSelectorFromString(@"gamma:")]; printf("%d\n",f(t,NSSelectorFromString(@"gamma:"),5)); unsigned n=0; Ivar*iv=class_copyIvarList(c,&n); printf("%u %s\n",n,ivar_getName(iv[0])); free(iv); objc_property_t p=class_getProperty(c,"q"); printf("%s\n",property_getName(p)); printf("%d %d\n",[t isKindOfClass:[NSObject class]],[t isMemberOfClass:[NSObject class]]); } return 0; }
