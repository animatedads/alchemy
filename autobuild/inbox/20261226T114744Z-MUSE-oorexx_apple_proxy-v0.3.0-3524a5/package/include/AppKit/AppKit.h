/* Proxy Apple API - AppKit declarations for clang syntax checking.
   A subset, written by Muse, not Apple headers. The ooRexx proxy
   objects behind this surface are stateful and render nothing. */
#ifndef PROXY_APPKIT_H
#define PROXY_APPKIT_H

#include <Foundation/Foundation.h>

typedef NSUInteger NSWindowStyleMask;
enum {
    NSWindowStyleMaskBorderless = 0,
    NSWindowStyleMaskTitled = 1,
    NSWindowStyleMaskClosable = 2,
    NSWindowStyleMaskMiniaturizable = 4,
    NSWindowStyleMaskResizable = 8
};
typedef NSUInteger NSBackingStoreType;
enum {
    NSBackingStoreRetained = 0,
    NSBackingStoreNonretained = 1,
    NSBackingStoreBuffered = 2
};
typedef NSInteger NSControlStateValue;
enum {
    NSControlStateValueMixed = -1,
    NSControlStateValueOff = 0,
    NSControlStateValueOn = 1
};
typedef NSInteger NSModalResponse;
enum {
    NSModalResponseCancel = 0,
    NSModalResponseOK = 1,
    NSAlertFirstButtonReturn = 1000,
    NSAlertSecondButtonReturn = 1001,
    NSAlertThirdButtonReturn = 1002
};
typedef NSUInteger NSAlertStyle;
enum {
    NSAlertStyleWarning = 0,
    NSAlertStyleInformational = 1,
    NSAlertStyleCritical = 2
};

@class NSWindow, NSView, NSMenu, NSMenuItem, NSColor, NSFont, NSImage,
    NSScreen, NSButton;

@interface NSResponder : NSObject
- (NSResponder *)nextResponder;
- (void)setNextResponder:(NSResponder *)responder;
- (BOOL)acceptsFirstResponder;
- (BOOL)becomeFirstResponder;
- (BOOL)resignFirstResponder;
@end

@interface NSView : NSResponder
- (id)initWithFrame:(NSRect)frame;
- (NSRect)frame;
- (void)setFrame:(NSRect)frame;
- (NSRect)bounds;
- (void)setBounds:(NSRect)bounds;
- (void)addSubview:(NSView *)view;
- (NSView *)superview;
- (NSArray *)subviews;
- (void)removeFromSuperview;
- (void)setHidden:(BOOL)hidden;
- (BOOL)isHidden;
- (void)setTag:(NSInteger)tag;
- (NSInteger)tag;
- (void)setNeedsDisplay:(BOOL)flag;
- (BOOL)needsDisplay;
- (NSWindow *)window;
- (void)drawRect:(NSRect)rect;
@end

@interface NSControl : NSView
- (void)setEnabled:(BOOL)enabled;
- (BOOL)isEnabled;
- (void)setTarget:(id)target;
- (id)target;
- (void)setAction:(SEL)action;
- (SEL)action;
- (void)setStringValue:(NSString *)string;
- (NSString *)stringValue;
- (void)setIntValue:(int)value;
- (int)intValue;
- (void)setDoubleValue:(double)value;
- (double)doubleValue;
- (BOOL)sendAction:(SEL)action to:(id)target;
- (void)setFont:(NSFont *)font;
- (NSFont *)font;
@end

@interface NSButton : NSControl
- (void)setTitle:(NSString *)title;
- (NSString *)title;
- (void)setState:(NSControlStateValue)state;
- (NSControlStateValue)state;
- (void)setButtonType:(NSUInteger)type;
- (void)setImage:(NSImage *)image;
- (NSImage *)image;
- (void)setKeyEquivalent:(NSString *)key;
- (NSString *)keyEquivalent;
- (void)performClick:(id)sender;
@end

@interface NSTextField : NSControl
- (void)setPlaceholderString:(NSString *)string;
- (NSString *)placeholderString;
- (void)setEditable:(BOOL)editable;
- (BOOL)isEditable;
- (void)setBezeled:(BOOL)bezeled;
@end

@interface NSTextView : NSView
- (void)setString:(NSString *)string;
- (NSString *)string;
- (void)setEditable:(BOOL)editable;
@end

@interface NSScrollView : NSView
- (void)setDocumentView:(NSView *)view;
- (NSView *)documentView;
- (void)setHasVerticalScroller:(BOOL)flag;
- (void)setHasHorizontalScroller:(BOOL)flag;
@end

@interface NSTableColumn : NSObject
- (id)initWithIdentifier:(id)identifier;
- (id)identifier;
- (void)setIdentifier:(id)identifier;
- (void)setWidth:(CGFloat)width;
- (CGFloat)width;
@end

@interface NSTableView : NSControl
- (void)addTableColumn:(NSTableColumn *)column;
- (NSInteger)numberOfColumns;
- (NSArray *)tableColumns;
- (void)setDataSource:(id)source;
- (id)dataSource;
- (void)setDelegate:(id)delegate;
- (id)delegate;
- (void)reloadData;
- (NSInteger)numberOfRows;
- (NSInteger)selectedRow;
@end

@interface NSWindow : NSResponder
- (id)initWithContentRect:(NSRect)rect styleMask:(NSWindowStyleMask)style
                  backing:(NSBackingStoreType)backing defer:(BOOL)defer;
- (void)setTitle:(NSString *)title;
- (NSString *)title;
- (void)setContentView:(NSView *)view;
- (NSView *)contentView;
- (void)makeKeyAndOrderFront:(id)sender;
- (void)orderFront:(id)sender;
- (void)orderOut:(id)sender;
- (void)close;
- (BOOL)isVisible;
- (BOOL)isKeyWindow;
- (NSRect)frame;
- (void)setFrame:(NSRect)rect display:(BOOL)display;
- (void)center;
- (void)setDelegate:(id)delegate;
- (id)delegate;
- (NSWindowStyleMask)styleMask;
- (void)setMinSize:(NSSize)size;
- (NSSize)minSize;
- (void)setReleasedWhenClosed:(BOOL)flag;
- (void)setMenu:(NSMenu *)menu;
@end

@interface NSPanel : NSWindow
- (void)setFloatingPanel:(BOOL)flag;
- (BOOL)isFloatingPanel;
@end

@interface NSApplication : NSResponder
+ (id)sharedApplication;
- (void)setDelegate:(id)delegate;
- (id)delegate;
- (void)setMainMenu:(NSMenu *)menu;
- (NSMenu *)mainMenu;
- (void)run;
- (void)terminate:(id)sender;
- (void)activateIgnoringOtherApps:(BOOL)flag;
- (NSArray *)windows;
- (NSWindow *)keyWindow;
- (NSWindow *)mainWindow;
@end

@interface NSMenuItem : NSObject
+ (id)separatorItem;
- (id)initWithTitle:(NSString *)title action:(SEL)action
      keyEquivalent:(NSString *)key;
- (BOOL)isSeparatorItem;
- (void)setTitle:(NSString *)title;
- (NSString *)title;
- (void)setAction:(SEL)action;
- (SEL)action;
- (void)setTarget:(id)target;
- (id)target;
- (void)setEnabled:(BOOL)enabled;
- (BOOL)isEnabled;
- (void)setState:(NSControlStateValue)state;
- (NSControlStateValue)state;
- (void)setSubmenu:(NSMenu *)menu;
- (NSMenu *)submenu;
- (NSString *)keyEquivalent;
@end

@interface NSMenu : NSObject
- (id)initWithTitle:(NSString *)title;
- (NSString *)title;
- (void)setTitle:(NSString *)title;
- (void)addItem:(NSMenuItem *)item;
- (NSMenuItem *)addItemWithTitle:(NSString *)title action:(SEL)action
                   keyEquivalent:(NSString *)key;
- (void)insertItem:(NSMenuItem *)item atIndex:(NSInteger)index;
- (void)removeItemAtIndex:(NSInteger)index;
- (void)removeAllItems;
- (NSInteger)numberOfItems;
- (NSMenuItem *)itemAtIndex:(NSInteger)index;
- (NSArray *)itemArray;
- (void)setSubmenu:(NSMenu *)menu forItem:(NSMenuItem *)item;
@end

@interface NSColor : NSObject
+ (id)colorWithRed:(CGFloat)red green:(CGFloat)green blue:(CGFloat)blue
             alpha:(CGFloat)alpha;
+ (id)redColor;
+ (id)greenColor;
+ (id)blueColor;
+ (id)blackColor;
+ (id)whiteColor;
+ (id)clearColor;
+ (id)systemRedColor;
+ (id)labelColor;
+ (id)windowBackgroundColor;
- (CGFloat)alphaComponent;
- (CGFloat)redComponent;
- (CGFloat)greenComponent;
- (CGFloat)blueComponent;
- (NSColor *)colorWithAlphaComponent:(CGFloat)alpha;
- (void)setFill;
- (void)setStroke;
@end

@interface NSFont : NSObject
+ (id)systemFontOfSize:(CGFloat)size;
+ (id)boldSystemFontOfSize:(CGFloat)size;
+ (id)fontWithName:(NSString *)name size:(CGFloat)size;
- (CGFloat)pointSize;
- (NSString *)fontName;
@end

@interface NSScreen : NSObject
+ (id)mainScreen;
+ (NSArray *)screens;
- (NSRect)frame;
- (NSRect)visibleFrame;
- (CGFloat)backingScaleFactor;
@end

@interface NSAlert : NSObject
- (void)setMessageText:(NSString *)text;
- (NSString *)messageText;
- (void)setInformativeText:(NSString *)text;
- (NSString *)informativeText;
- (void)setAlertStyle:(NSAlertStyle)style;
- (NSAlertStyle)alertStyle;
- (NSButton *)addButtonWithTitle:(NSString *)title;
- (NSModalResponse)runModal;
@end

@interface NSImage : NSObject
+ (id)imageNamed:(NSString *)name;
- (id)initWithSize:(NSSize)size;
- (NSSize)size;
- (void)setSize:(NSSize)size;
- (void)setName:(NSString *)name;
- (NSString *)name;
- (BOOL)isValid;
@end

#endif
