#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface NSObject(Tap) -(instancetype)tap:(void(^)(id))b; @end @implementation NSObject(Tap) -(instancetype)tap:(void(^)(id))b{ b(self); return self; } @end
@interface Bld:NSObject @property(readonly) Bld*(^name)(NSString*); @property(readonly) Bld*(^size)(int); @property(copy) NSString*n; @property int s; @end
@implementation Bld -(Bld*(^)(NSString*))name{ return ^Bld*(NSString*x){ self.n=x; return self; }; } -(Bld*(^)(int))size{ return ^(int x){ self.s=x; return self; }; } @end
int main(){ @autoreleasepool{ Bld*b=[Bld new].name(@"box").size(4); printf("%s %d\n",b.n.UTF8String,b.s); NSMutableArray*a=[[NSMutableArray new] tap:^(NSMutableArray*x){ [x addObject:@1]; }]; printf("%lu\n",(unsigned long)a.count); } return 0; }
