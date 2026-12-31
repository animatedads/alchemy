#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
int *a=malloc(5*sizeof(int)); for(int i=0;i<5;i++) a[i]=i*i; int s=0; for(int i=0;i<5;i++) s+=a[i]; printf("%d\n",s); free(a); char *t=strdup("abc"); t[0]=toupper(t[0]); printf("%s %lu\n",t,strlen(t)); free(t); int *z=calloc(3,sizeof(int)); z=realloc(z,6*sizeof(int)); z[5]=2; printf("%d\n",z[0]+z[5]); free(z);
} return 0; }
