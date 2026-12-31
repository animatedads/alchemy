#import <Foundation/Foundation.h>
@class Context;
@protocol Renderable <NSObject> - (void)renderInto:(NSMutableString *)out context:(Context *)c; @end
@interface Node : NSObject <Renderable> { NSUInteger line; } @property (nonatomic) NSUInteger line; + (void)registerTag:(NSString *)t; + (Class)classForTag:(NSString *)t; + (instancetype)nodeWithArguments:(NSArray *)a line:(NSUInteger)n; - (BOOL)takesBody; @end
@interface TextNode : Node { NSString *text; } - (id)initWithText:(NSString *)t; @end
@interface ExprNode : Node { NSString *path; NSArray *filters; } @end
@interface BlockNode : Node { @protected NSMutableArray *kids; NSArray *arguments; } @property (nonatomic, retain) NSArray *arguments; - (void)addKid:(Node *)n; @end
@interface NSObject (TemplateValue) - (BOOL)templateTruth; @end
