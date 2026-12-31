#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
@interface Cnt2:NSEnumerator{ int i,n; } -(id)initTo:(int)n; @end @implementation Cnt2 -(id)initTo:(int)k{ if((self=[super init])) n=k; return self; } -(id)nextObject{ return i<n?@(i++):nil; } @end
int main(){ @autoreleasepool{ Cnt2*c=[[Cnt2 alloc] initTo:4]; id x; while((x=[c nextObject])) printf("%d ",[x intValue]); puts(""); NSEnumerator*e=[@[@"a",@"b",@"c"] objectEnumerator]; [e nextObject]; printf("%s\n",[[e allObjects] componentsJoinedByString:@","].UTF8String); for(id y in [[Cnt2 alloc] initTo:3]) printf("%d ",[y intValue]); puts(""); } return 0; }
