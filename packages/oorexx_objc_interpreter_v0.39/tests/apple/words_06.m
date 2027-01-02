#import <Foundation/Foundation.h>
@interface A : NSObject @property (nonatomic, weak) IBOutlet id t; @property (nonatomic, strong) IBOutletCollection(NSString) NSArray *all; @property (nonatomic) IBInspectable int n; - (IBAction)tap:(nullable id)sender; @end IB_DESIGNABLE @interface B : A @end @implementation A { IBOutlet NSString *old; } - (IBAction)tap:(id)s { puts("tap"); } @end @implementation B @end
int main(void) { [[B new] tap:nil];
return 0; }
