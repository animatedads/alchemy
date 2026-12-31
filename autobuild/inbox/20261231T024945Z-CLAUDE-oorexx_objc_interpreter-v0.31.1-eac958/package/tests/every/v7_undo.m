#import <Foundation/Foundation.h>
@interface Cmd:NSObject @property(strong) id t; @property SEL s; @property(strong) id a; @end @implementation Cmd @end
@interface Doc:NSObject{ NSMutableArray<NSInvocation*>*u; } @property(nonatomic,copy) NSString*text; -(void)undo; @end
@implementation Doc -(id)init{ if((self=[super init])){ u=[NSMutableArray new]; _text=@""; } return self; }
-(void)setText:(NSString*)t{ NSMethodSignature*g=[self methodSignatureForSelector:_cmd]; NSInvocation*i=[NSInvocation invocationWithMethodSignature:g]; i.selector=_cmd; i.target=self; NSString*old=_text; [i setArgument:&old atIndex:2]; [i retainArguments]; [u addObject:i]; _text=[t copy]; }
-(void)undo{ NSInvocation*i=u.lastObject; if(!i){ puts("nothing"); return; } [i invoke]; [u removeLastObject]; [u removeLastObject]; } @end
int main(){ @autoreleasepool{ Doc*d=[Doc new]; d.text=@"a"; d.text=@"ab"; d.text=@"abc"; [d undo]; puts(d.text.UTF8String); [d undo]; puts(d.text.UTF8String); [d undo]; printf("[%s]\n",d.text.UTF8String); [d undo]; } return 0; }
