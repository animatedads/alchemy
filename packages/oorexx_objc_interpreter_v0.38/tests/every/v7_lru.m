#import <Foundation/Foundation.h>
@interface Node:NSObject @property(strong) id key,val; @property(strong) Node*next; @property(weak) Node*prev; @end
@implementation Node @end
@interface LRU:NSObject -(instancetype)initWithCap:(NSUInteger)c; -(id)get:(id)k; -(void)put:(id)v for:(id)k; @end
@implementation LRU{ NSMutableDictionary<id,Node*>*m; Node*h,*t; NSUInteger cap; }
-(instancetype)initWithCap:(NSUInteger)c{ if(self=[super init]){ cap=c; m=[NSMutableDictionary dictionary]; h=[Node new]; t=[Node new]; h.next=t; t.prev=h; } return self; }
-(void)cut:(Node*)n{ n.prev.next=n.next; n.next.prev=n.prev; } -(void)front:(Node*)n{ n.next=h.next; n.prev=h; h.next.prev=n; h.next=n; }
-(id)get:(id)k{ Node*n=m[k]; if(!n) return nil; [self cut:n]; [self front:n]; return n.val; }
-(void)put:(id)v for:(id)k{ Node*n=m[k]; if(n){ n.val=v; [self get:k]; return; } if(m.count==cap){ Node*o=t.prev; [self cut:o]; [m removeObjectForKey:o.key]; } n=[Node new]; n.key=k; n.val=v; m[k]=n; [self front:n]; }
-(NSString*)description{ NSMutableArray*a=[NSMutableArray array]; for(Node*n=h.next;n!=t;n=n.next)[a addObject:[NSString stringWithFormat:@"%@=%@",n.key,n.val]]; return [a componentsJoinedByString:@" "]; } @end
int main(){ @autoreleasepool{ LRU*c=[[LRU alloc] initWithCap:2]; [c put:@1 for:@"a"]; [c put:@2 for:@"b"]; [c get:@"a"]; [c put:@3 for:@"c"]; printf("%s %s\n",[[c description] UTF8String],[c get:@"b"]?"yes":"no"); [c put:@9 for:@"a"]; printf("%s\n",c.description.UTF8String); } return 0; }
