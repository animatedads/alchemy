#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
typedef struct N { int v; struct N *next; } N; N *h=NULL; for(int i=0;i<4;i++){ N *n=malloc(sizeof(N)); n->v=i; n->next=h; h=n; } int s=0; for(N *n=h;n;n=n->next) s=s*10+n->v; printf("%d\n",s); while(h){ N *t=h->next; free(h); h=t; } int **m=malloc(2*sizeof(int*)); for(int i=0;i<2;i++){ m[i]=malloc(3*sizeof(int)); for(int j=0;j<3;j++) m[i][j]=i*3+j; } printf("%d\n",m[1][2]); for(int i=0;i<2;i++) free(m[i]); free(m);
} return 0; }
