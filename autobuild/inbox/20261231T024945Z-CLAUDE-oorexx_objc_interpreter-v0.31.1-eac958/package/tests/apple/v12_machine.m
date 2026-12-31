#import <Foundation/Foundation.h>
int main(void) { NSLock *l = [NSLock new]; l.name = @"door"; [l lock]; [l unlock]; NSProcessInfo *p = [NSProcessInfo processInfo]; printf("%s %d %d\n", l.name.UTF8String, p.processorCount > 0, p.operatingSystemVersionString.length > 0); return 0; }
