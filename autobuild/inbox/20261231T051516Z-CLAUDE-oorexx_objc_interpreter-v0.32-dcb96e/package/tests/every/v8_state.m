#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <ctype.h>
#include <math.h>
typedef NS_OPTIONS(NSUInteger,Flag){ FA=1<<0,FB=1<<1,FC=1<<2 }; 
@interface M:NSObject @property(nonatomic,copy) NSString*state; @property(nonatomic) Flag flags; +(instancetype)shared; -(void)on:(NSString*)s do:(void(^)(M*))b; -(void)fire:(NSString*)s; @end
@implementation M{ NSMutableDictionary<NSString*,NSMutableArray*>*h; } +(instancetype)shared{ static M*m; static dispatch_once_t t; dispatch_once(&t,^{ m=[self new]; }); return m; } -(id)init{ if((self=[super init])) h=[NSMutableDictionary new]; return self; }
-(void)on:(NSString*)s do:(void(^)(M*))b{ (h[s]=h[s]?:[NSMutableArray new]); [h[s] addObject:[b copy]]; } -(void)fire:(NSString*)s{ for(void(^b)(M*) in h[s]) b(self); } -(void)setState:(NSString*)s{ if([s isEqual:_state]) return; NSString*o=_state; _state=[s copy]; printf("%s>%s ",o?o.UTF8String:"-",s.UTF8String); [self fire:s]; } @end
@interface W:NSObject @end @implementation W -(void)observeValueForKeyPath:(NSString*)k ofObject:(id)o change:(NSDictionary*)c context:(void*)x{ printf("[%s %s->%s]",k.UTF8String,[c[NSKeyValueChangeOldKey] description].UTF8String,[c[NSKeyValueChangeNewKey] description].UTF8String); } @end
int main(){ @autoreleasepool{ M*m=[M shared]; [m on:@"run" do:^(M*x){ x.flags|=FA|FC; }]; [m on:@"stop" do:^(M*x){ x.flags&=~FA; }]; W*w=[W new]; [m addObserver:w forKeyPath:@"flags" options:NSKeyValueObservingOptionOld|NSKeyValueObservingOptionNew context:NULL]; m.state=@"run"; m.state=@"run"; m.state=@"stop"; [m removeObserver:w forKeyPath:@"flags"]; m.flags=0; printf("\n%d\n",m==[M shared]); } return 0; }
