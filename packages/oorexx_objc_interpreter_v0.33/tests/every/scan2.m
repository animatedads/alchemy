#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
int a,b,n; char w[10],x[10]; n=sscanf("12-34 abc,def","%d-%d %[a-z],%s",&a,&b,w,x); printf("%d %d %d %s %s\n",n,a,b,w,x); unsigned h; sscanf("0xff 10","%x",&h); printf("%u\n",h); float f; char c; n=sscanf("1.25z","%f%c",&f,&c); printf("%d %.2f %c\n",n,f,c); n=sscanf("abc","%d",&a); printf("%d\n",n); n=sscanf("","%d",&a); printf("%d\n",n); long l; sscanf("-99999999999","%ld",&l); printf("%ld\n",l); char three[4]; sscanf("abcdef","%3s",three); printf("%s\n",three);
} return 0; }
