// expect TYPE 4
#import <Foundation/Foundation.h>
int main() { FILE *f = fopen("/tmp/a", "w");
fgetc(f); return 0; }
