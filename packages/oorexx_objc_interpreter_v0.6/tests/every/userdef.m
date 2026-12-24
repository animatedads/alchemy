#import <Foundation/Foundation.h>
int main(int argc, const char *argv[]) { @autoreleasepool {
NSUserDefaults *u=[NSUserDefaults standardUserDefaults]; [u setInteger:5 forKey:@"n"]; [u setObject:@"v" forKey:@"s"]; printf("%ld %s\n",(long)[u integerForKey:@"n"],[[u stringForKey:@"s"] UTF8String]);
} return 0; }
