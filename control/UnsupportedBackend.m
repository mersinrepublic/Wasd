// UnsupportedBackend.m

#import "UnsupportedBackend.h"

@interface UnsupportedBackend ()
@property (nonatomic, copy) NSString *reason;
@property (nonatomic, readwrite) VeloInputBackendState state;
@end

@implementation UnsupportedBackend

- (instancetype)initWithReason:(NSString *)reason {
    self = [super init];
    if (self) {
        _reason = [reason copy] ?: @"Desteklenen girdi backend'i bulunamadi.";
        _state = VeloInputBackendStateUnavailable;
    }
    return self;
}

- (instancetype)init {
    return [self initWithReason:@"Desteklenen girdi backend'i bulunamadi."];
}

- (NSString *)backendName { return @"Unsupported (girdi yok)"; }
- (NSArray<NSNumber *> *)supportedKeys { return @[]; }
- (BOOL)isAvailable { return NO; }
- (NSString *)lastError { return self.reason; }

- (void)sendKeyDown:(VeloKey)key {
    NSLog(@"[VELO WASD] UnsupportedBackend: tus gonderilmedi (%@) — %@",
          VeloKeyTitle(key), self.reason);
}
- (void)sendKeyUp:(VeloKey)key { /* no-op */ }
- (void)releaseAllKeys { /* no-op */ }

@end
