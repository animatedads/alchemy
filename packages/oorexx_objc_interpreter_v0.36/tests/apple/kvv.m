#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface Mod:NSObject @property(nonatomic,strong) NSMutableArray*items; @property int n; @end @implementation Mod -(id)init{ if((self=[super init])) _items=[NSMutableArray new]; return self; } -(BOOL)validateN:(id*)v error:(NSError**)e{ if([*v intValue]<0){ *v=@0; } return YES; } -(NSUInteger)countOfThings{ return 3; } -(id)objectInThingsAtIndex:(NSUInteger)i{ return @(i*i); } @end
int main(){ @autoreleasepool{ Mod*m=[Mod new]; [[m mutableArrayValueForKey:@"items"] addObject:@"z"]; printf("%lu\n",(unsigned long)m.items.count); id v=@-4; NSError*e=nil; [m validateValue:&v forKey:@"n" error:&e]; printf("%d\n",[v intValue]); NSArray*t=[m valueForKey:@"things"]; printf("%lu %d\n",(unsigned long)[t count],[t[2] intValue]); NSDictionary*d=[m dictionaryWithValuesForKeys:@[@"n"]]; printf("%d\n",[d[@"n"] intValue]); } return 0; }
