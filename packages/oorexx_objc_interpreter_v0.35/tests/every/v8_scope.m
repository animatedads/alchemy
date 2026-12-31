#import <Foundation/Foundation.h>
@interface V:NSObject{ int iv; } @property(copy) void(^cb)(void); @property int n; -(void)go; @end
@implementation V -(void)go{ __weak typeof(self) w=self; self.cb=^{ __strong typeof(self) self=w; self.n++; printf("n %d\n",self.n); }; }
-(void)go2{ __weak __typeof__(self) w=self; self.cb=^{ __strong __typeof__(self) s=w; if(!s) return; s.n+=10; printf("n %d %d\n",s.n,(int)sizeof(self)); }; }
-(void)dealloc{ puts("~V"); } @end
int main(){ @autoreleasepool{
 { V*v=[V new]; [v go]; v.cb(); v.cb(); } puts("-");
 { V*v=[V new]; [v go2]; v.cb(); } puts("-");
 NSObject*o=[NSObject new]; __weak NSObject*w=o; void(^f)(void)=^{ __strong __typeof__(w) o=w; printf("%d\n",o!=nil); }; f(); o=nil; f();
 int i=5; int(^g)(void)=^{ int t=0; for(int i=0;i<3;i++) t+=i; { int i=9; t+=i; } return t+i; }; i=100; printf("%d\n",g());
 NSString*s=@"out"; void(^h)(NSArray*)=^(NSArray*a){ for(NSString*s in a) printf("%s ",s.UTF8String); @try{ @throw [NSException exceptionWithName:@"N" reason:nil userInfo:nil]; }@catch(NSException*s){ printf("%s ",s.name.UTF8String); } void(^k)(void)=^{ puts(s.UTF8String); }; k(); }; s=@"changed"; h(@[@"a",@"b"]);
 } return 0; }
