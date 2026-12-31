#import <Foundation/Foundation.h>
#include "vm.h"
extern NSString *const CompilerException;
@interface Program : NSObject { @private word *_code; size_t _count, _room; NSMutableArray *_lines; } - (void)emit:(enum op)op, ...; - (size_t)here; - (void)patch:(size_t)at with:(word)v; - (const word *)code; - (size_t)count; @end
@interface Compiler : NSObject { NSScanner *_in; Program *_out; NSMutableArray *_scopes; NSMutableDictionary *_functions; } + (Program *)compile:(NSString *)source; @end
