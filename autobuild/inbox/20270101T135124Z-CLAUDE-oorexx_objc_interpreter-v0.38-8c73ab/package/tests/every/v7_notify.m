#import <Foundation/Foundation.h>
@interface Ear:NSObject @property int heard; @end
@implementation Ear -(void)on:(NSNotification*)n{ self.heard++; printf("%s %s\n",n.name.UTF8String,[n.userInfo[@"k"] UTF8String]); } @end
int main(){ @autoreleasepool{ Ear*e=[Ear new]; NSNotificationCenter*c=[NSNotificationCenter defaultCenter]; [c addObserver:e selector:@selector(on:) name:@"Ping" object:nil]; [c postNotificationName:@"Ping" object:nil userInfo:@{@"k":@"v"}]; [c postNotificationName:@"Pong" object:nil]; [c removeObserver:e]; [c postNotificationName:@"Ping" object:nil]; printf("%d\n",e.heard); } return 0; }
