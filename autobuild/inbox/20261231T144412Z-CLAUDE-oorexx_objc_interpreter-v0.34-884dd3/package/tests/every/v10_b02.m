#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#import <objc/runtime.h>
#include <string.h>
#include <math.h>
typedef enum{ Red=1,Black }Color; typedef struct rb{ int key; Color c; struct rb*l,*r,*p; }rb; static rb nilnode={0,Black,0,0,0},*NIL_=&nilnode; static rb*root;
static void rot(rb*x,int left){ rb*y=left?x->r:x->l; if(left){ x->r=y->l; if(y->l!=NIL_) y->l->p=x; }else{ x->l=y->r; if(y->r!=NIL_) y->r->p=x; } y->p=x->p; if(!x->p) root=y; else if(x==x->p->l) x->p->l=y; else x->p->r=y; if(left) y->l=x; else y->r=x; x->p=y; }
static void ins(int k){ rb*z=malloc(sizeof*z); *z=(rb){k,Red,NIL_,NIL_,NULL}; rb*y=NULL,*x=root; while(x&&x!=NIL_){ y=x; x=k<x->key?x->l:x->r; } z->p=y; if(!y) root=z; else if(k<y->key) y->l=z; else y->r=z; while(z->p&&z->p->c==Red){ rb*g=z->p->p; int L=z->p==g->l; rb*u=L?g->r:g->l; if(u->c==Red){ z->p->c=u->c=Black; g->c=Red; z=g; }else{ if(z==(L?z->p->r:z->p->l)){ z=z->p; rot(z,L); } z->p->c=Black; g->c=Red; rot(g,!L); } } root->c=Black; }
static int walk(rb*n,int d){ if(n==NIL_) return 0; int a=walk(n->l,d+1); printf("%d%c ",n->key,n->c==Red?'r':'b'); int b=walk(n->r,d+1); return 1+(a>b?a:b); } static void drop(rb*n){ if(n==NIL_) return; drop(n->l); drop(n->r); free(n); }
int main(){ int v[]={41,38,31,12,19,8,55,60}; for(int i=0;i<8;i++) ins(v[i]); int h=walk(root,0); printf("h%d\n",h); drop(root); return 0; }
