#import "Simulation.h"
@interface Customer : NSObject { @public double arrived; int number; } @end
@interface Teller : NSObject { NSString *name; BOOL busy; double meanService; } - (id)initWithName:(NSString *)n mean:(double)m; - (BOOL)busy; - (double)serviceTimeIn:(Simulation *)s; - (void)setBusy:(BOOL)b; - (NSString *)name; + (Class)tellerClassFor:(NSString *)kind; @end
@interface ManagerTeller : Teller @end
@interface Bank : NSObject { NSMutableArray *line, *tellers; int served, seen, lost; } - (void)hire:(Teller *)t; - (void)open:(Simulation *)s with:(id)nothing; - (NSString *)summary; @end
