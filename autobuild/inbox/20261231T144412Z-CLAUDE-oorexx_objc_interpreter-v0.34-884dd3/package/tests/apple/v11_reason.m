#import <Foundation/Foundation.h>
int main(void) { NSLog(@"%@", [NSError errorWithDomain:@"D" code:3 userInfo:@{NSLocalizedFailureReasonErrorKey: @"The disk is full."}].localizedDescription); return 0; }
