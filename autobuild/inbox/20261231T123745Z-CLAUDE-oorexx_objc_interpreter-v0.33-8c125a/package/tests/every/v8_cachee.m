#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface Im:NSObject @property int k; @end @implementation Im @end
int main(){ @autoreleasepool{ NSCache*c=[NSCache new]; c.name=@"n"; Im*i=[Im new]; i.k=4; [c setObject:i forKey:@"a"]; [c setObject:@"s" forKey:@2]; printf("%d %s %d\n",[[c objectForKey:@"a"] k],[[c objectForKey:@2] UTF8String],[c objectForKey:@"z"]==nil); [c removeObjectForKey:@"a"]; printf("%d ",[c objectForKey:@"a"]==nil); [c removeAllObjects]; printf("%d\n",[c objectForKey:@2]==nil); NSMapTable*m=[NSMapTable strongToStrongObjectsMapTable]; [m setObject:@1 forKey:@"q"]; printf("%lu %d\n",(unsigned long)m.count,[[m objectForKey:@"q"] intValue]); NSHashTable*h=[NSHashTable hashTableWithOptions:NSPointerFunctionsStrongMemory]; [h addObject:@"x"]; [h addObject:@"x"]; printf("%lu %d\n",(unsigned long)h.count,[h containsObject:@"x"]); } return 0; }
