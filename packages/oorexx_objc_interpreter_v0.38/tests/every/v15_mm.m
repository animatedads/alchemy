#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool { void *mem = malloc(4); memcpy(mem, "abcd", 4); NSData *nc = [NSData dataWithBytes:mem length:4]; printf("%lu\n", (unsigned long)nc.length); free(mem); } return 0; }
