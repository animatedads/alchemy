#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
char b[32]; strcpy(b,"ab"); strcat(b,"cd"); snprintf(b+4,20,"-%d",7); printf("%s %d %d\n",b,strncmp(b,"abx",2),atoi("42")); char *q=strchr(b,'c'); printf("%s\n",q); memset(b,0,sizeof(b)); printf("%lu\n",strlen(b)); int x[3]={1,2,3},y[3]; memcpy(y,x,sizeof(x)); printf("%d\n",y[2]);
} return 0; }
