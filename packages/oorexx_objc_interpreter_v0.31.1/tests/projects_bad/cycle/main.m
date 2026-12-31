#import "B.h"
A*make(void);
int main(){ @autoreleasepool{ A*a=make(); a.b=[B new]; a.b.a=a; } return 0; }
