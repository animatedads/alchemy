#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
@interface Heap<T>:NSObject{ NSMutableArray<T>*a; NSComparator cmp; } -(instancetype)initWith:(NSComparator)c; -(void)push:(T)x; -(T)pop; @property(readonly) NSUInteger count; @end
@implementation Heap -(instancetype)initWith:(NSComparator)c{ if(self=[super init]){ a=[NSMutableArray new]; cmp=[c copy]; } return self; } -(NSUInteger)count{ return a.count; } -(void)push:(id)x{ [a addObject:x]; NSUInteger i=a.count-1; while(i>0){ NSUInteger p=(i-1)/2; if(cmp(a[p],a[i])!=NSOrderedDescending) break; [a exchangeObjectAtIndex:p withObjectAtIndex:i]; i=p; } }
-(id)pop{ if(!a.count) return nil; id r=a[0]; a[0]=a.lastObject; [a removeLastObject]; NSUInteger i=0,n=a.count; for(;;){ NSUInteger l=2*i+1,m=i; if(l<n&&cmp(a[l],a[m])==NSOrderedAscending) m=l; if(l+1<n&&cmp(a[l+1],a[m])==NSOrderedAscending) m=l+1; if(m==i) break; [a exchangeObjectAtIndex:m withObjectAtIndex:i]; i=m; } return r; } @end
int main(){ @autoreleasepool{ Heap<NSNumber*>*h=[[Heap alloc] initWith:^(id x,id y){ return [x compare:y]; }]; for(NSNumber*n in @[@5,@3,@8,@1,@9,@2]) [h push:n]; while(h.count) printf("%d ",[h pop].intValue); printf("%d\n",[h pop]==nil); } return 0; }
