#import <Foundation/Foundation.h>
/* Deliberately wrong: lenght is not a selector. The check must fail. */
int main(void) {
    NSString *s = @"hello";
    return (int)[s lenght];
}
