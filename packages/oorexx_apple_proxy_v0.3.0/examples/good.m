#import <Foundation/Foundation.h>
#import <AppKit/AppKit.h>

@interface Controller : NSObject
- (void)buttonClicked:(id)sender;
@end

@implementation Controller
- (void)buttonClicked:(id)sender { NSLog(@"clicked %@", [sender title]); }
@end

int main(void) {
    NSAutoreleasePool *pool = [[NSAutoreleasePool alloc] init];
    NSString *name = @"world";
    NSArray *items = [NSArray arrayWithObjects:@"a", @"b", nil];
    NSLog(@"hello %@, %lu items", name, (unsigned long)[items count]);
    NSWindow *window = [[NSWindow alloc]
        initWithContentRect:NSMakeRect(0, 0, 480, 360)
                  styleMask:NSWindowStyleMaskTitled | NSWindowStyleMaskClosable
                    backing:NSBackingStoreBuffered
                      defer:NO];
    [window setTitle:@"Proxy"];
    NSButton *button = [[NSButton alloc] initWithFrame:NSMakeRect(10, 10, 80, 24)];
    [button setTitle:@"Press"];
    Controller *controller = [[Controller alloc] init];
    [button setTarget:controller];
    [button setAction:@selector(buttonClicked:)];
    [[window contentView] addSubview:button];
    [window makeKeyAndOrderFront:nil];
    [[NSApplication sharedApplication] run];
    [pool drain];
    return 0;
}
