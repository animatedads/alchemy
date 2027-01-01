// expect XML_ERROR 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { [[NSXMLDocument alloc] initWithXMLString: @"<a>" options: 0 error: NULL]; } return 0; }
