// expect NOT_HERE 3 arc
#import <Foundation/Foundation.h>
int main(void) { [[NSXMLDocument alloc] initWithXMLString: @"<!DOCTYPE a [<!ENTITY b \"c\">]><a>&b;</a>" options: 0 error: NULL]; return 0; }
