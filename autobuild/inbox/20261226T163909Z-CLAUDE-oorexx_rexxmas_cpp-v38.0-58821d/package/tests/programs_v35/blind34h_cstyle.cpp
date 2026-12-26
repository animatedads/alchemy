#include <cstdio>
#include <cstdlib>
#include <cstring>
#define MAX 8
typedef struct node { char key[12]; int count; struct node *next; } node;
static node *table[MAX];
static unsigned hash(const char *s){ unsigned h=5381; while(*s) h=h*33u^(unsigned char)*s++; return h%MAX; }
static node *look(const char *k,int make){ unsigned h=hash(k); for(node *p=table[h];p!=NULL;p=p->next) if(strcmp(p->key,k)==0) return p; if(!make) return NULL; node *p=(node*)malloc(sizeof(node)); strncpy(p->key,k,sizeof(p->key)-1); p->key[sizeof(p->key)-1]='\0'; p->count=0; p->next=table[h]; table[h]=p; return p; }
int main(void){ const char *text="to be or not to be that is the question to"; char buf[64]; strncpy(buf,text,sizeof buf-1); buf[63]=0; for(char *w=strtok(buf," ");w;w=strtok(NULL," ")) look(w,1)->count++; const char *ask[]={"to","be","question","hamlet"}; for(size_t i=0;i<sizeof ask/sizeof *ask;i++){ node *p=look(ask[i],0); printf("%-9s %d\n",ask[i],p?p->count:0); } int freed=0; for(int i=0;i<MAX;i++) while(table[i]){ node *n=table[i]->next; free(table[i]); table[i]=n; freed++; } printf("%d freed\n",freed); return 0; }
