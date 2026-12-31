#import <Foundation/Foundation.h>
#import <dispatch/dispatch.h>
#include <math.h>
int main(){ @autoreleasepool{ id r=@{@"a&b":@[@1,@-2.5,@NO,@"<x>"],@"d":[@"hey" dataUsingEncoding:NSUTF8StringEncoding],@"e":@{},@"f":@[]}; NSError*e=nil; NSData*x=[NSPropertyListSerialization dataWithPropertyList:r format:NSPropertyListXMLFormat_v1_0 options:0 error:&e]; NSMutableDictionary*m=[NSPropertyListSerialization propertyListWithData:x options:NSPropertyListMutableContainers format:NULL error:&e]; printf("%d ",[m isEqual:r]); [m[@"f"] addObject:@"new"]; printf("%lu\n",(unsigned long)[m[@"f"] count]); id bad=[NSPropertyListSerialization propertyListWithData:[@"junk{" dataUsingEncoding:4] options:0 format:NULL error:&e]; printf("%d %d\n",bad==nil,e!=nil); } return 0; }
