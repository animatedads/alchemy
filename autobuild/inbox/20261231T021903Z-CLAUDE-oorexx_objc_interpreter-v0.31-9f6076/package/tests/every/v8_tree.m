#import <Foundation/Foundation.h>
#import <objc/runtime.h>
#include <ctype.h>
#include <math.h>
@interface N<K:id<NSObject>>:NSObject{ @public N*l,*r; } @property(strong) K key; @property(weak) N*up; @end @implementation N @end
@interface T:NSObject<NSFastEnumeration>{ N*root; NSUInteger count; NSMutableArray*flat; } @end
@implementation T -(void)add:(id)k{ N*n=[N new]; n.key=k; if(!root){ root=n; count=1; return; } N*p=root; for(;;){ NSComparisonResult c=[k compare:p.key]; if(c==NSOrderedSame) return; N*__strong*s=c<0?&p->l:&p->r; if(!*s){ *s=n; n.up=p; count++; return; } p=*s; } }
-(void)walk:(N*)n with:(void(^)(id,int))f depth:(int)d{ if(!n) return; [self walk:n->l with:f depth:d+1]; f(n.key,d); [self walk:n->r with:f depth:d+1]; }
-(NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState*)s objects:(id __unsafe_unretained[])b count:(NSUInteger)n{ if(s->state==0){ flat=[NSMutableArray new]; [self walk:root with:^(id k,int d){ [self->flat addObject:k]; } depth:0]; } return [flat countByEnumeratingWithState:s objects:b count:n]; } @end
int main(){ @autoreleasepool{ T*t=[T new]; for(NSString*w in [@"the quick brown fox jumps over the lazy dog" componentsSeparatedByString:@" "]) [t add:w]; for(NSString*k in t) printf("%s ",k.UTF8String); puts(""); } return 0; }
