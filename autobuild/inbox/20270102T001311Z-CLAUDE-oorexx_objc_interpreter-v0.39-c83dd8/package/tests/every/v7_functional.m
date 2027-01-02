#import <Foundation/Foundation.h>
@interface NSArray(Fn) -(NSArray*)map:(id(^)(id))f; -(NSArray*)filter:(BOOL(^)(id))f; -(id)reduce:(id)s with:(id(^)(id,id))f; @end
@implementation NSArray(Fn) -(NSArray*)map:(id(^)(id))f{ NSMutableArray*r=[NSMutableArray arrayWithCapacity:self.count]; for(id x in self)[r addObject:f(x)]; return [r copy]; }
-(NSArray*)filter:(BOOL(^)(id))f{ return [self objectsAtIndexes:[self indexesOfObjectsPassingTest:^BOOL(id o,NSUInteger i,BOOL*stop){ return f(o); }]]; }
-(id)reduce:(id)s with:(id(^)(id,id))f{ __block id a=s; [self enumerateObjectsUsingBlock:^(id o,NSUInteger i,BOOL*stop){ a=f(a,o); }]; return a; } @end
typedef int(^Op)(int); static Op compose(Op f,Op g){ return ^int(int x){ return f(g(x)); }; }
int main(){ @autoreleasepool{ NSArray*a=@[@1,@2,@3,@4,@5]; NSNumber*s=[[[a filter:^BOOL(id x){ return [x intValue]%2; }] map:^id(id x){ return @([x intValue]*[x intValue]); }] reduce:@0 with:^id(id p,id q){ return @([p intValue]+[q intValue]); }]; printf("%d %d\n",s.intValue,compose(^(int x){return x+1;},^(int x){return x*10;})(4)); } return 0; }
