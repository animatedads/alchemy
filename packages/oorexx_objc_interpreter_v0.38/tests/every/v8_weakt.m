#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <math.h>
@interface O:NSObject @property int k; @end @implementation O @end
int main(){ @autoreleasepool{ NSHashTable*h=[NSHashTable weakObjectsHashTable]; O*a=[O new]; a.k=1; [h addObject:a]; @autoreleasepool{ O*b=[O new]; b.k=2; [h addObject:b]; printf("%d ",[h containsObject:b]); } printf("%lu\n",(unsigned long)h.allObjects.count); for(O*x in h) printf("%d\n",x.k); NSMapTable*m=[NSMapTable strongToWeakObjectsMapTable]; [m setObject:a forKey:@"a"]; printf("%d ",[[m objectForKey:@"a"] k]); printf("\n"); } return 0; }
