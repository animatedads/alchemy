#import <Foundation/Foundation.h>
@interface TreeN:NSObject<NSFastEnumeration>{ @public NSInteger v; TreeN*l,*r; NSMutableArray*flat; unsigned long muts; } -(void)add:(NSInteger)x; @end
@implementation TreeN -(void)add:(NSInteger)x{ muts++; TreeN*__strong*p=x<v?&l:&r; if(*p)[*p add:x]; else { *p=[TreeN new]; (*p)->v=x; } }
-(void)walk:(void(^)(TreeN*))f{ [l walk:f]; f(self); [r walk:f]; }
-(NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState*)s objects:(__unsafe_unretained id*)b count:(NSUInteger)n{ if(s->state==0){ flat=[NSMutableArray array]; [self walk:^(TreeN*t){ [flat addObject:@(t->v)]; }]; s->mutationsPtr=&muts; } NSUInteger c=0; s->itemsPtr=b; while(s->state<flat.count&&c<2){ b[c++]=flat[s->state++]; } printf("<%lu>",(unsigned long)c); return c; } @end
int main(){ @autoreleasepool{ TreeN*t=[TreeN new]; t->v=5; for(NSNumber*n in @[@3,@8,@1,@4]) [t add:n.integerValue]; for(NSNumber*n in t) printf("%d ",n.intValue); puts(""); for(id n in t){ if([n intValue]==3) continue; if([n intValue]>4) break; printf("%d ",[n intValue]); } puts(""); } return 0; }
