// expect XML_NUMBER 3
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { [[NSXMLElement elementWithName: @"a"] setObjectValue: @12]; } return 0; }
