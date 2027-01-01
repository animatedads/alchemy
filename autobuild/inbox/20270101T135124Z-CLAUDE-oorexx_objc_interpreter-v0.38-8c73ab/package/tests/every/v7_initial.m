#import <Foundation/Foundation.h>
#import <objc/runtime.h>
static int k; @interface A1:NSObject @end @implementation A1 +(void)initialize{ if(self==[A1 class]) k++; printf("<%s>",class_getName(self)); } +(void)load{ k+=10; } @end
@interface A2:A1 @end @implementation A2 @end @interface A3:A2 @end @implementation A3 +(void)initialize{ [super initialize]; printf("<own>"); } @end
int main(){ @autoreleasepool{ printf("%d ",k); [A3 new]; [A2 class]; [A1 new]; printf(" %d\n",k); } return 0; }
