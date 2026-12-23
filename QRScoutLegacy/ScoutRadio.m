#import "ScoutRadio.h"
#import "ScoutOutbox.h"
#import <CoreBluetooth/CoreBluetooth.h>

// The laptop polls an encrypted GATT mailbox. Reading never removes an entry.
@interface ScoutRadio () <CBPeripheralManagerDelegate>
@end
@implementation ScoutRadio {
    ScoutOutbox *_box;
    CBPeripheralManager *_manager;
    NSUUID *_lead;
    NSDate *_lastSeen;
    NSData *_frame;
    NSTimer *_timer;
    BOOL _enabled;
}
- (instancetype)initWithBox:(ScoutOutbox *)box {
    if ((self = [super init])) _box = box;
    return self;
}
- (BOOL)enabled { return _enabled; }
- (void)stop {
    _enabled = NO;
    [_timer invalidate];
    _timer = nil;
    _lead = nil;
    _frame = nil;
    _manager.delegate = nil;
    if (_manager && _manager.state == (NSInteger)CBPeripheralManagerStatePoweredOn) {
        [_manager stopAdvertising];
        [_manager removeAllServices];
    }
    _manager = nil;
    self.changed(@"Bluetooth off • QR available");
}
- (void)start {
    [self stop];
    _enabled = YES;
    _manager = [[CBPeripheralManager alloc] initWithDelegate:self queue:dispatch_get_main_queue()];
    _timer = [NSTimer scheduledTimerWithTimeInterval:3 target:self selector:@selector(expire:) userInfo:nil repeats:YES];
}
- (void)expire:(NSTimer *)timer {
    if (_lead && -[_lastSeen timeIntervalSinceNow] > 16) {
        _lead = nil;
        _frame = nil;
        self.changed(@"Waiting for FieldScout • queued entries will retry");
    }
}
- (void)peripheralManagerDidUpdateState:(CBPeripheralManager *)manager {
    _lead = nil;
    if (manager.state != (NSInteger)CBPeripheralManagerStatePoweredOn) {
        self.changed(@"Bluetooth unavailable • use QR");
        return;
    }
    NSString *uuid = [NSString stringWithFormat:@"8324%@%ld-9810-4b7a-b445-19aa011cb001",
                       [_box.code substringToIndex:3], (long)_box.station];
    CBMutableService *service = [[CBMutableService alloc] initWithType:[CBUUID UUIDWithString:uuid] primary:YES];
    service.characteristics = @[[[CBMutableCharacteristic alloc]
        initWithType:[CBUUID UUIDWithString:@"83240000-9810-4b7a-b445-19aa011cb002"]
        properties:CBCharacteristicPropertyRead | CBCharacteristicPropertyWrite value:nil
        permissions:CBAttributePermissionsReadEncryptionRequired | CBAttributePermissionsWriteEncryptionRequired]];
    [manager addService:service];
}
- (void)peripheralManager:(CBPeripheralManager *)manager didAddService:(CBService *)service error:(NSError *)error {
    if (error) { self.changed(error.localizedDescription); return; }
    [manager startAdvertising:@{CBAdvertisementDataServiceUUIDsKey:@[service.UUID],
        CBAdvertisementDataLocalNameKey:[NSString stringWithFormat:@"QR%ld",(long)_box.station]}];
}
- (void)peripheralManagerDidStartAdvertising:(CBPeripheralManager *)manager error:(NSError *)error {
    self.changed(error ? error.localizedDescription : @"Waiting for FieldScout • keep QRScout open");
}
- (void)peripheralManager:(CBPeripheralManager *)manager didReceiveReadRequest:(CBATTRequest *)req {
    if (![_lead isEqual:req.central.identifier]) {
        [manager respondToRequest:req withResult:CBATTErrorInsufficientAuthorization];
        return;
    }
    _lastSeen = [NSDate date];
    if (!req.offset) _frame = [_box.frame dataUsingEncoding:NSASCIIStringEncoding];
    if (!_frame || req.offset > _frame.length) {
        [manager respondToRequest:req withResult:CBATTErrorInvalidOffset];
        return;
    }
    req.value = [_frame subdataWithRange:NSMakeRange(req.offset, _frame.length - req.offset)];
    [manager respondToRequest:req withResult:CBATTErrorSuccess];
}
- (void)peripheralManager:(CBPeripheralManager *)manager didReceiveWriteRequests:(NSArray<CBATTRequest *> *)requests {
    CBATTRequest *req = requests.firstObject;
    NSString *msg = [[NSString alloc] initWithData:req.value encoding:NSASCIIStringEncoding];
    CBATTError result = CBATTErrorInsufficientAuthorization;
    if (requests.count == 1 && !req.offset && (!_lead || [_lead isEqual:req.central.identifier])) {
        if ([msg isEqual:[@"H" stringByAppendingString:_box.code]]) {
            _lead = req.central.identifier;
            _lastSeen = [NSDate date];
            result = CBATTErrorSuccess;
            self.changed(@"Connected to FieldScout");
        } else if (_lead && [msg length] == 17 && [@"ADC" containsString:[msg substringToIndex:1]]) {
            NSDictionary *entry = _box.pending;
            if ([_box acknowledge:msg]) {
                result = CBATTErrorSuccess;
                self.changed([NSString stringWithFormat:@"Match %@ • %@",entry[@"match"],
                    [msg hasPrefix:@"C"] ? @"Conflict — review QR with lead" : @"Saved in FieldScout"]);
            } else result = CBATTErrorUnlikelyError;
        }
    }
    [manager respondToRequest:req withResult:result];
}
@end
