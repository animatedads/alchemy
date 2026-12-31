#import <Foundation/Foundation.h>
#include <float.h>
#include <math.h>
typedef struct N{ struct N*next; char name[8]; int v; } N; static N*head=NULL;
static N**find(const char*n){ N**p=&head; while(*p&&strcmp((*p)->name,n)) p=&(*p)->next; return p; }
static void put(const char*n,int v){ N**p=find(n); if(!*p){ *p=malloc(sizeof(N)); if(!*p) abort(); (*p)->next=NULL; strncpy((*p)->name,n,7); (*p)->name[7]=0; } (*p)->v=v; }
static int del(const char*n){ N**p=find(n); N*x=*p; if(!x) return 0; *p=x->next; free(x); return 1; }
int main(){ put("a",1); put("b",2); put("longername",3); put("a",9); printf("%d%d\n",del("b"),del("b")); for(N*p=head;p;p=p->next) printf("%s=%d ",p->name,p->v); puts(""); while(head) del(head->name); printf("%d\n",head==NULL); return 0; }
