#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
int i,j; for(i=0;i<3;i++) for(j=0;j<3;j++) if(i*j==2) goto out; out: printf("%d %d\n",i,j); int n=0; retry: n++; if(n<4) { if(n==2) goto retry; goto retry; } printf("%d\n",n); while(1) { goto done; } done:; printf("end\n");
} return 0; }
