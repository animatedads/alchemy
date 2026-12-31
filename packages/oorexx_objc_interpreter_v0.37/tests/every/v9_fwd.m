#import <Foundation/Foundation.h>
struct opaque; typedef struct opaque *Handle; struct node; struct node{ int v; struct node*next; };
extern int later; int peek(void){ return later; } int later=5; extern int later;
int main(){ Handle h=NULL; struct node a={1,NULL},b={2,&a}; struct node*p=NULL; printf("%d %d %zu %zu %d\n",h==NULL,b.next->v,sizeof(struct node),sizeof *p->next,peek()); @autoreleasepool{ NSMapTable*t=[NSMapTable strongToWeakObjectsMapTable]; @autoreleasepool{ NSObject*o=[NSObject new]; [t setObject:o forKey:@"k"]; } printf("%d %s:%d\n",[t objectForKey:@"k"]==nil,[@(__FILE__) lastPathComponent].length>0?"f":"-",__LINE__); } return 0; }
