// expect XPATH_ERROR 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { [[NSXMLElement elementWithName: @"a"] nodesForXPath: @"b[" error: NULL]; } return 0; }
