#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Lz2:NSObject @property(nonatomic,strong) NSMutableDictionary*memo; @property(nonatomic) int miss; -(unsigned long long)fib:(int)n; @end
@implementation Lz2 -(NSMutableDictionary*)memo{ if(!_memo){ _memo=[[NSMutableDictionary alloc] init]; } return _memo; } -(unsigned long long)fib:(int)n{ if(n<2) return n; NSNumber*c=self.memo[@(n)]; if(c) return c.unsignedLongLongValue; self.miss++; unsigned long long v=[self fib:n-1]+[self fib:n-2]; self.memo[@(n)]=@(v); return v; } @end
@interface One:NSObject +(instancetype)shared; @property NSInteger hits; @end @implementation One +(instancetype)shared{ static One*o; static dispatch_once_t t; dispatch_once(&t,^{ o=[[self alloc] init]; }); return o; } @end
int main(){ @autoreleasepool{ Lz2*z=[Lz2 new]; printf("%llu %d\n",[z fib:80],z.miss); [One shared].hits++; One.shared.hits+=2; printf("%ld %d\n",(long)[One shared].hits,[One shared]==[One shared]); } return 0; }
