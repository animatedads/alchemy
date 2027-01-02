// expect NSGenericException 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
@interface E:NSObject<NSFastEnumeration>{ @public NSMutableArray*a; unsigned long m; } @end @implementation E -(NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState*)s objects:(id __unsafe_unretained [])b count:(NSUInteger)n{ if(s->state) return 0; s->state=1; s->itemsPtr=b; s->mutationsPtr=&m; b[0]=a[0]; b[1]=a[1]; return 2; } @end
int main(){ @autoreleasepool{ E*e=[E new]; e->a=[@[@1,@2] mutableCopy]; for(id x in e){ puts([x stringValue].UTF8String); e->m++; } } return 0; }
