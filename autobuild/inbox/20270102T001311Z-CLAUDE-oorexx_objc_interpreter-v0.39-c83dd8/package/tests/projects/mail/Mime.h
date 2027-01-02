#import <Foundation/Foundation.h>
#define MIME_LINE 76
@protocol MimePart; typedef NSObject<MimePart> *MimePartRef;
@protocol MimePart <NSObject> - (NSString *)contentType; - (NSData *)body; @optional - (NSString *)filename; @end
@interface NSData (Mime) - (NSString *)base64Lines; + (NSData *)dataWithBase64:(NSString *)s; - (NSString *)quotedPrintable; + (NSData *)dataWithQuotedPrintable:(NSString *)s; @end
@interface NSString (Mime) - (NSString *)encodedWord; - (NSString *)decodedWords; - (NSString *)headerFolded; @end
@interface Message : NSObject <MimePart> { NSMutableArray *headers; NSMutableArray *parts; NSData *body; } - (void)setHeader:(NSString *)n value:(NSString *)v; - (NSString *)header:(NSString *)n; - (NSArray *)parts; - (void)addPart:(MimePartRef)p; - (void)setText:(NSString *)t; - (NSString *)text; - (NSString *)wire; + (Message *)messageFromWire:(NSString *)w; @end
@interface Attachment : NSObject <MimePart> { NSString *name, *type; NSData *data; } + (Attachment *)attachment:(NSData *)d type:(NSString *)t name:(NSString *)n; @end
