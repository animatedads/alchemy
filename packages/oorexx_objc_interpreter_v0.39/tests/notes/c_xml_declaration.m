// expect XML_DECLARATION 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { printf("%s\n", [[[[NSXMLDocument alloc] initWithRootElement: [NSXMLElement elementWithName: @"a"]] XMLString] UTF8String]); } return 0; }
