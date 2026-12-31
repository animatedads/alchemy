#import "Money.h"
@class Ledger;
@protocol LedgerAudit - (BOOL)ledger:(Ledger *)l mayPost:(NSArray *)entries why:(NSString **)why; @end
@interface Ledger : NSObject { NSMutableArray *_posted; NSMutableDictionary *_balances; id <LedgerAudit> _audit; struct { unsigned open : 1; unsigned year : 12; } _state; NSUndoManager *_undo; } @property (nonatomic, assign) id <LedgerAudit> audit; @property (nonatomic, readonly) NSUndoManager *undo; + (Ledger *)sharedLedger; - (BOOL)post:(NSString *)memo entries:(Entry *)first, ... NS_REQUIRES_NIL_TERMINATION; - (cents)balance:(NSString *)account; - (NSString *)trial; - (void)close; - (int)year; @end
