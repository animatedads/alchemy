#import <Foundation/Foundation.h>
@interface K:NSObject @property int a; @end @implementation K @end
int main(){ @autoreleasepool{ @try{ [[K new] valueForKey:@"zz"]; }@catch(NSException*e){ printf("%d\n",[e.name isEqual:NSUndefinedKeyException]); } NSError*e; [NSString stringWithContentsOfFile:@"/nix" encoding:4 error:&e]; puts([NSFileSize length]>0?"y":"n"); NSString*const all[]={NSMallocException,NSFileType}; printf("%s\n",all[0].UTF8String); } return 0; }
