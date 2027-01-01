// expect NULL_POINTER 6
#import <Foundation/Foundation.h>
#import <objc/runtime.h>
@interface T:NSObject -(NSString*)mk; -(int)two:(int)x; @end @implementation T -(NSString*)mk{ return [NSString stringWithFormat:@"%d",4]; } -(int)two:(int)x{ return 2*x; } @end
@interface E:NSObject<NSFastEnumeration> @end @implementation E -(NSUInteger)countByEnumeratingWithState:(NSFastEnumerationState*)s objects:(id __unsafe_unretained [])b count:(NSUInteger)n{ if(s->state) return 0; s->state=1; s->itemsPtr=b; b[0]=@"x"; return 1; } @end
int main(){ @autoreleasepool{ for(id x in [E new]) puts([x UTF8String]); } return 0; }
