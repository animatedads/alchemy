#include <stdio.h>
#include <stdlib.h>
typedef struct n{ int v; struct n*next,*prev; }n;
static n*add(n*h,int v){ n*x=malloc(sizeof*x); x->v=v; if(!h){ x->next=x->prev=x; return x; } x->prev=h->prev; x->next=h; h->prev->next=x; h->prev=x; return h; }
int main(){ n*h=NULL; for(int i=1;i<=7;i++) h=add(h,i); while(h->next!=h){ for(int i=0;i<2;i++) h=h->next; n*d=h; printf("%d ",d->v); d->prev->next=d->next; d->next->prev=d->prev; h=d->next; free(d); } printf("last %d\n",h->v); free(h); return 0; }
