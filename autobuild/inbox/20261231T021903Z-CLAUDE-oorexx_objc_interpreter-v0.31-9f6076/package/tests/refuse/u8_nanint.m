// expect UB_CONVERSION 4
#import <Foundation/Foundation.h>
int main(){ double d=0.0/0.0;
int i=(int)d; printf("%d",i); return 0; }
