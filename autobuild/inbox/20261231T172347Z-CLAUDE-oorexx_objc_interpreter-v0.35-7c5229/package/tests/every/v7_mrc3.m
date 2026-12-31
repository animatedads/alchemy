#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Hd:NSObject{ NSString*_t; } -(id)initT:(NSString*)t; -(NSString*)t; -(void)setT:(NSString*)t; @end @implementation Hd -(id)initT:(NSString*)t{ if((self=[super init])) _t=[t retain]; return self; } -(NSString*)t{ return [[_t retain] autorelease]; } -(void)setT:(NSString*)t{ if(t!=_t){ [_t release]; _t=[t copy]; } } -(void)dealloc{ printf("~%s\n",_t.UTF8String); [_t release]; [super dealloc]; } @end
int main(){ NSAutoreleasePool*p=[[NSAutoreleasePool alloc] init]; Hd*h=[[Hd alloc] initT:@"one"]; NSMutableArray*a=[NSMutableArray array]; [a addObject:h]; [h release]; NSString*s=[h t]; [h setT:@"two"]; puts(s.UTF8String); [a removeAllObjects]; puts("left"); [p drain]; return 0; }
