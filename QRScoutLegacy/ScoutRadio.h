#import <Foundation/Foundation.h>
@class ScoutOutbox;
@interface ScoutRadio : NSObject
@property(nonatomic,copy) void (^changed)(NSString *);
@property(nonatomic,readonly) BOOL enabled;
- (instancetype)initWithBox:(ScoutOutbox *)box;
- (void)start;
- (void)stop;
@end
