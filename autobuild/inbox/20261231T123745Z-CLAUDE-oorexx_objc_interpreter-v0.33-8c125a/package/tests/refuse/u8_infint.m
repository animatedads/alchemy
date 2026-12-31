// expect UB_CONVERSION 4
#import <Foundation/Foundation.h>
int main(){ double d=1e300;
long i=(long)d; printf("%ld",i); return 0; }
