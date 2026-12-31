#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Ev:NSObject{ NSMutableDictionary<NSString*,NSMutableArray<void(^)(id)>*>*h; } -(NSUInteger)on:(NSString*)n do:(void(^)(id))b; -(void)fire:(NSString*)n with:(id)x; -(void)off:(NSString*)n at:(NSUInteger)i; @end
@implementation Ev -(NSUInteger)on:(NSString*)n do:(void(^)(id))b{ h=h?:[NSMutableDictionary new]; if(!h[n])h[n]=[NSMutableArray new]; [h[n] addObject:[b copy]]; return h[n].count-1; } -(void)fire:(NSString*)n with:(id)x{ for(void(^b)(id) in [h[n] copy]) b(x); } -(void)off:(NSString*)n at:(NSUInteger)i{ [h[n] removeObjectAtIndex:i]; } @end
int main(){ @autoreleasepool{ Ev*e=[Ev new]; __block int t=0; [e on:@"add" do:^(id x){ t+=[x intValue]; }]; NSUInteger i=[e on:@"add" do:^(NSNumber*x){ printf("got %d\n",x.intValue); }]; [e fire:@"add" with:@3]; [e off:@"add" at:i]; [e fire:@"add" with:@4]; [e fire:@"none" with:nil]; printf("%d\n",t); } return 0; }
