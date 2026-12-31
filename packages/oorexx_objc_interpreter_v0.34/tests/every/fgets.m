#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
char line[80]; int n=0; while (fgets(line,sizeof(line),stdin)) { n++; line[strcspn(line,"\n")]=0; printf("%d:%s\n",n,line); }
} return 0; }
