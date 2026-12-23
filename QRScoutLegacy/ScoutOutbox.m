#import "ScoutOutbox.h"

@implementation ScoutOutbox {
    NSURL *_url;
    NSDictionary *_state;
}
- (instancetype)initWithURL:(NSURL *)url {
    if ((self = [super init])) {
        _url = url;
        _state = [NSDictionary dictionaryWithContentsOfURL:url] ?: @{};
    }
    return self;
}
- (NSString *)code { return _state[@"code"]; }
- (NSInteger)station { return [_state[@"station"] integerValue]; }
- (NSArray *)entries { return _state[@"entries"] ?: @[]; }
- (NSDictionary *)pending {
    for (NSDictionary *entry in self.entries)
        if ([entry[@"status"] isEqual:@"Queued"]) return entry;
    return nil;
}
- (BOOL)save:(NSDictionary *)next {
    if (![next writeToURL:_url atomically:YES]) return NO;
    _state = next;
    return YES;
}
- (BOOL)configure:(NSString *)code station:(NSInteger)station {
    if (code.length != 10 || [code rangeOfCharacterFromSet:
        [[NSCharacterSet characterSetWithCharactersInString:@"0123456789"] invertedSet]].location != NSNotFound ||
        station < 1 || station > 6) return NO;
    if (self.pending && (![code isEqual:self.code] || station != self.station)) return NO;
    return [self save:@{@"station":@(station), @"code":code, @"entries":self.entries}];
}
- (BOOL)submit:(NSString *)payload match:(NSString *)match team:(NSString *)team {
    if (!self.code || ![payload hasPrefix:@"QRSCOUT3-"] || payload.length > 245 ||
        match.integerValue <= 0 || team.integerValue <= 0) return NO;
    for (NSDictionary *entry in self.entries)
        if ([entry[@"status"] isEqual:@"Queued"] && [entry[@"payload"] isEqual:payload]) return YES;
    NSString *identifier = [[[NSUUID UUID].UUIDString stringByReplacingOccurrencesOfString:@"-" withString:@""] substringToIndex:16];
    NSDictionary *entry = @{@"id":identifier, @"payload":payload, @"match":match, @"team":team,
                             @"status":@"Queued", @"station":@(self.station), @"date":[NSDate date]};
    NSMutableDictionary *next = [_state mutableCopy];
    next[@"entries"] = [self.entries arrayByAddingObject:entry];
    return [self save:next];
}
- (NSString *)frame {
    NSDictionary *head = self.pending;
    return head ? [NSString stringWithFormat:@"%@|%@",head[@"id"],head[@"payload"]] : @"-";
}
- (BOOL)acknowledge:(NSString *)message {
    NSDictionary *head = self.pending;
    if (message.length != 17) return NO;
    NSString *identifier = [message substringFromIndex:1];
    if ([message hasPrefix:@"Q"]) {
        for (NSDictionary *entry in self.entries) {
            if ([entry[@"id"] isEqual:identifier] && [entry[@"status"] isEqual:@"Review with lead"]) head = entry;
        }
    }
    if (!head || ![identifier isEqual:head[@"id"]]) return NO;
    NSString *status = @{@"A":@"Saved", @"D":@"Already saved", @"C":@"Review with lead",
                         @"Q":@"Scanned manually"}[[message substringToIndex:1]];
    if (!status) return NO;
    NSMutableDictionary *updated = [head mutableCopy], *next = [_state mutableCopy];
    updated[@"status"] = status;
    NSMutableArray *entries = [self.entries mutableCopy];
    entries[[entries indexOfObject:head]] = updated;
    next[@"entries"] = entries;
    return [self save:next];
}
@end
