#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
typedef struct Node { int v; struct Node *next; } Node; Node a={1,NULL},b={2,&a}; int s=0; for(Node *n=&b;n;n=n->next) s=s*10+n->v; printf("%d\n",s); Node c=b; c.v=9; printf("%d %d\n",b.v,c.v); Node arr[2]={{3,NULL},{4,NULL}}; printf("%d\n",arr[1].v); Node *h=malloc(sizeof(Node)); h->v=7; h->next=NULL; printf("%d\n",h->v); free(h);
} return 0; }
