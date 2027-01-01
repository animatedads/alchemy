#import <Foundation/Foundation.h>
#include <string.h>
#include <stddef.h>
@protocol Dg<NSObject> @optional -(void)got:(int)x; -(BOOL)may:(int)x; @end
@interface Em:NSObject @property(nonatomic,weak) id<Dg> d; -(void)run; @end @implementation Em -(void)run{ for(int i=0;i<4;i++){ if([self.d respondsToSelector:@selector(may:)]&&![self.d may:i]) continue; [self.d got:i]; } } @end
@interface Rx:NSObject<Dg> @property NSMutableString*s; @end @implementation Rx -(id)init{ if((self=super.init)) _s=NSMutableString.string; return self; } -(void)got:(int)x{ [_s appendFormat:@"%d,",x]; } -(BOOL)may:(int)x{ return x%2; } @end
@interface NSArray(Fn) -(NSArray*)map:(id(^)(id))f; -(id)fold:(id)z with:(id(^)(id,id))f; @end @implementation NSArray(Fn) -(NSArray*)map:(id(^)(id))f{ NSMutableArray*r=[NSMutableArray arrayWithCapacity:self.count]; [self enumerateObjectsUsingBlock:^(id o,NSUInteger i,BOOL*st){ [r addObject:f(o)?:NSNull.null]; }]; return r; } -(id)fold:(id)z with:(id(^)(id,id))f{ for(id x in self) z=f(z,x); return z; } @end
int main(){ @autoreleasepool{ Em*e=Em.new; @autoreleasepool{ Rx*r=Rx.new; e.d=r; [e run]; printf("%s\n",r.s.UTF8String); r=nil; } [e run]; printf("%d\n",e.d==nil); id v=[[@[@1,@2,@3] map:^(NSNumber*n){ return @(n.intValue*n.intValue); }] fold:@0 with:^(NSNumber*a,NSNumber*b){ return @(a.intValue+b.intValue); }]; printf("%d %d\n",[v intValue],[Rx conformsToProtocol:@protocol(Dg)]); switch([v intValue]){ case 0 ... 9: puts("low"); break; case 14: puts("fourteen"); default: puts("fall"); } } return 0; }
