#import <Foundation/Foundation.h>
typedef struct Tree{ int v; struct Tree*l,*r; } Tree;
static Tree*add(Tree*t,int v){ if(!t){ t=calloc(1,sizeof*t); t->v=v; return t; } if(v<t->v) t->l=add(t->l,v); else t->r=add(t->r,v); return t; }
static int depth(const Tree*t){ return t?1+MAX(depth(t->l),depth(t->r)):0; }
static void walk(Tree*t,void(^f)(int)){ if(!t)return; walk(t->l,f); f(t->v); walk(t->r,f); free(t); }
int main(){ @autoreleasepool{ Tree*t=NULL; int a[]={5,2,8,1,9,3}; for(size_t i=0;i<sizeof a/sizeof*a;i++) t=add(t,a[i]); printf("%d ",depth(t)); NSMutableArray*o=[NSMutableArray new]; walk(t,^(int v){ [o addObject:@(v)]; }); puts([[o componentsJoinedByString:@" "] UTF8String]); struct{unsigned a:3,b:5;}bf={5,17}; bf.a+=4; printf("%d %d %zu\n",bf.a,bf.b,sizeof bf); } return 0; }
