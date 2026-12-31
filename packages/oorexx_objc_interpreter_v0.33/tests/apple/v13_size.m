#import <Foundation/Foundation.h>
int main(void) { @autoreleasepool {
 long long v[] = {0, 1, 2, 999, 1000, 1023, 1024, 1500, 1536, 2500, 999499, 999500, 1000000, 1234567, 1250000, 1048576, 123456789, 1000000000, 1234567890, 1536000000000LL, 5LL << 40, -1500};
 for (int s = 0; s < 4; s++) { printf("%d:", s); for (int i = 0; i < 22; i++) printf(" %s;", [NSByteCountFormatter stringFromByteCount:v[i] countStyle:s].UTF8String); printf("\n"); }
 NSByteCountFormatter *f = [NSByteCountFormatter new]; f.allowedUnits = NSByteCountFormatterUseKB; printf("%s\n", [f stringFromByteCount:1234567].UTF8String); f.allowedUnits = NSByteCountFormatterUseMB; printf("%s\n", [f stringFromByteCount:1234567].UTF8String); f.includesUnit = NO; printf("%s\n", [f stringFromByteCount:1234567].UTF8String); f.includesUnit = YES; f.allowedUnits = 0; f.zeroPadsFractionDigits = YES; printf("%s\n", [f stringFromByteCount:2000000].UTF8String); f.includesActualByteCount = YES; printf("%s\n", [f stringFromByteCount:1234567].UTF8String); f.allowsNonnumericFormatting = NO; printf("%s\n", [f stringFromByteCount:0].UTF8String);
} return 0; }
