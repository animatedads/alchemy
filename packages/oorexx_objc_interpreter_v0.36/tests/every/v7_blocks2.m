#import <Foundation/Foundation.h>
typedef void(^Done)(NSError*,NSString*); 
@interface Net:NSObject @property(copy) Done done; -(void)go:(BOOL)ok then:(Done)d; @end @implementation Net -(void)go:(BOOL)ok then:(Done)d{ self.done=d; if(ok) self.done(nil,@"data"); else self.done([NSError errorWithDomain:@"n" code:404 userInfo:nil],nil); self.done=nil; } @end
typedef int(^Cnt)(void); static Cnt counter(void){ __block int n=0; return ^{ return ++n; }; }
int main(){ @autoreleasepool{ Net*n=[Net new]; for(int i=0;i<2;i++)[n go:i then:^(NSError*e,NSString*s){ if(e) printf("err %ld\n",(long)e.code); else printf("ok %s\n",s.UTF8String); }]; int(^a)(void)=counter(),(^b)(void)=counter(); a(); a(); printf("%d %d\n",a(),b()); NSMutableArray*l=[NSMutableArray array]; for(int i=0;i<3;i++)[l addObject:^{ return i*i; }]; for(int(^f)(void) in l) printf("%d ",f()); puts(""); __block int(^fib)(int); fib=^(int k){ return k<2?k:fib(k-1)+fib(k-2); }; printf("%d\n",fib(10)); fib=nil; } return 0; }
