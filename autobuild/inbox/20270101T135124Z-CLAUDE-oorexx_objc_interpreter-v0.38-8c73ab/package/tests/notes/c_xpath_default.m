// expect XPATH_DEFAULT 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { [[[NSXMLElement alloc] initWithXMLString: @"<a xmlns=\"u:a\"><b/></a>" error: NULL] nodesForXPath: @"b" error: NULL]; } return 0; }
