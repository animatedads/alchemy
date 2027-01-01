// expect XML_LAYOUT 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { printf("%s\n", [[[NSXMLElement elementWithName: @"a"] XMLStringWithOptions: NSXMLNodePrettyPrint] UTF8String]); } return 0; }
