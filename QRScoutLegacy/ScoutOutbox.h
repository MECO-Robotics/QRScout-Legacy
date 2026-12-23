#import <Foundation/Foundation.h>

@interface ScoutOutbox : NSObject
@property(nonatomic,readonly) NSString *code;
@property(nonatomic,readonly) NSInteger station;
@property(nonatomic,readonly) NSArray<NSDictionary *> *entries;
@property(nonatomic,readonly) NSDictionary *pending;
@property(nonatomic,readonly) NSString *frame;
- (instancetype)initWithURL:(NSURL *)url;
- (BOOL)configure:(NSString *)code station:(NSInteger)station;
- (BOOL)submit:(NSString *)payload match:(NSString *)match team:(NSString *)team;
- (BOOL)acknowledge:(NSString *)message;
@end
