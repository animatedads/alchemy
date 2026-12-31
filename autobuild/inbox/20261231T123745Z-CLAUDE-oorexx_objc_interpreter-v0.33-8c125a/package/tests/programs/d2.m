// refuse DEADLOCK
#import <Foundation/Foundation.h>
int main(void) { NSMutableString *s = [NSMutableString string]; for (int i = 0; i < 700; i++) [s appendString:@"0123456789012345678901234567890123456789012345678901234567890123456789012345678901234567890123456789"]; NSTask *t = [NSTask new]; NSPipe *out = [NSPipe pipe]; t.launchPath = @"/bin/echo"; t.arguments = @[ s ]; t.standardOutput = out; [t launch];
 [t waitUntilExit];
 return 0; }
