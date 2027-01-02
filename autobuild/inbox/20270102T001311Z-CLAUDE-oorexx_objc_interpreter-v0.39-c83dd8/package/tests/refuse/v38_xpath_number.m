// expect NOT_HERE 3 arc
#import <Foundation/Foundation.h>
int main(void) { [[NSXMLElement elementWithName: @"a"] nodesForXPath: @"count(b)" error: NULL]; return 0; }
