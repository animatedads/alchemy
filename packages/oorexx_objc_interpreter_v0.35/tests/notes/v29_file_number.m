// expect FILE_NUMBER 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSFileHandle *h;
h = [[NSFileHandle alloc] initWithFileDescriptor:77]; @try { [h readDataToEndOfFile]; } @catch (NSException *e) { puts("no"); } } return 0; }
