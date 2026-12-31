#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface Base:NSObject @end @implementation Base +(void)initialize{ printf("init %s\n",class_getName(self)); } -(void)dealloc{ puts("~Base"); } @end
@interface Der:Base{ Base*inner; } @end @implementation Der -(id)init{ if((self=[super init])) inner=[Base new]; return self; } -(void)dealloc{ puts("~Der"); } @end
int main(){ @autoreleasepool{ { Der*d=[Der new]; puts("made"); d=nil; puts("gone"); } __weak Base*w; { Base*b=[Base new]; w=b; printf("%d\n",w!=nil); } printf("%d\n",w!=nil); } return 0; }
