// expect SECURE_PLIST 4
#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { NSData *d = [NSKeyedArchiver archivedDataWithRootObject:@[@"a"] requiringSecureCoding:YES error:NULL];
  NSLog(@"%@", [NSKeyedUnarchiver unarchivedObjectOfClass:[NSArray class] fromData:d error:NULL]);
} return 0; }
