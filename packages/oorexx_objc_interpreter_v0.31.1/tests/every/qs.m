#import <Foundation/Foundation.h>
static int cmp(const void *x,const void *y) { return *(const int *)x - *(const int *)y; }
int main(int argc, const char *argv[]) { @autoreleasepool {
int a[]={5,2,9,1}; qsort(a,4,sizeof(int),cmp); for(int i=0;i<4;i++) printf("%d ",a[i]); printf("\n"); char s[]="a,b;c"; for(char *t=strtok(s,",;");t;t=strtok(NULL,",;")) printf("[%s]",t); printf("\n"); char *e; long v=strtol("42abc",&e,10); printf("%ld %s\n",v,e); printf("%.2f\n",strtod("3.14xyz",&e)); printf("%s\n",strrchr("a/b/c",'/')); printf("%s\n",strstr("hello world","wor"));
} return 0; }
