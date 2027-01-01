#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>
@interface Node<T>:NSObject @property(nonatomic,strong) T v; @property(nonatomic,strong) NSMutableArray<Node<T>*>*kids; @property(nonatomic,weak) Node*up; +(instancetype)n:(T)v; -(instancetype)add:(Node<T>*)k; @end
@implementation Node +(instancetype)n:(id)v{ Node*x=[self new]; x.v=v; x.kids=[@[] mutableCopy]; return x; } -(instancetype)add:(Node*)k{ k.up=self; [self.kids addObject:k]; return self; } -(NSUInteger)depth{ return self.up?1+self.up.depth:0; } @end
static void bfs(Node*r,void(^f)(Node*,BOOL*)){ NSMutableArray*q=[NSMutableArray arrayWithObject:r]; BOOL stop=NO; while(q.count&&!stop){ Node*n=q.firstObject; [q removeObjectAtIndex:0]; f(n,&stop); [q addObjectsFromArray:n.kids]; } }
int main(){ @autoreleasepool{ Node*r=[[[Node n:@"a"] add:[[Node n:@"b"] add:[Node n:@"d"]]] add:[Node n:@"c"]]; bfs(r,^(Node*n,BOOL*st){ printf("%s%lu ",[n.v UTF8String],(unsigned long)[n depth]); if([n.v isEqual:@"c"]) *st=YES; }); puts(""); } return 0; }
