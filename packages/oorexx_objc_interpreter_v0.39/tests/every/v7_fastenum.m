#import <Foundation/Foundation.h>
@interface Range2:NSObject<NSFastEnumeration>{ int a,b; } -(id)initFrom:(int)x to:(int)y; @end
@implementation Range2{ NSMutableArray *_keep; } -(id)initFrom:(int)x to:(int)y{ if((self=[super init])){a=x;b=y;_keep=[NSMutableArray array]; for(int i=a;i<b;i++)[_keep addObject:@(i)];} return self; }
-(NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState*)s objects:(id __unsafe_unretained [])buf count:(NSUInteger)n{ return [_keep countByEnumeratingWithState:s objects:buf count:n]; } @end
int main(){ @autoreleasepool{ int t=0; for(NSNumber *n in [[Range2 alloc] initFrom:2 to:6]) t+=n.intValue; printf("%d\n",t); } return 0; }
