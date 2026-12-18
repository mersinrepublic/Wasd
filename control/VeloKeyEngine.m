// VeloKeyEngine.m

#import "VeloKeyEngine.h"
#import "KeyboardEventBackend.h"
#import "BluetoothHIDBackend.h"
#import "UnsupportedBackend.h"
#import "VeloPrefs.h"

NSString *VeloKeyTitle(VeloKey key) {
    switch (key) {
        case VeloKeyW: return @"W";
        case VeloKeyA: return @"A";
        case VeloKeyS: return @"S";
        case VeloKeyD: return @"D";
        case VeloKeySpace: return @"SPACE";
        case VeloKeyShift: return @"SHIFT";
        case VeloKeyE: return @"E";
        case VeloKeyF: return @"F";
        default: return @"?";
    }
}

NSInteger VeloKeyHIDUsage(VeloKey key) {
    switch (key) {
        case VeloKeyW: return 0x1A;
        case VeloKeyA: return 0x04;
        case VeloKeyS: return 0x16;
        case VeloKeyD: return 0x07;
        case VeloKeySpace: return 0x2C;
        case VeloKeyShift: return 0xE1; // LeftShift
        case VeloKeyE: return 0x08;
        case VeloKeyF: return 0x09;
        default: return 0;
    }
}

NSArray<NSNumber *> *VeloAllKeys(void) {
    NSMutableArray *a = [NSMutableArray array];
    for (NSInteger i = 0; i < VeloKeyCount; i++) [a addObject:@(i)];
    return [a copy];
}

@interface VeloKeyEngine ()
@property (nonatomic, readwrite, strong) id<VeloInputBackend> activeBackend;
@property (nonatomic) NSMutableSet<NSNumber *> *pressed;
@end

@implementation VeloKeyEngine

- (instancetype)init {
    self = [super init];
    if (self) {
        _pressed = [NSMutableSet set];
        _activeBackend = [[UnsupportedBackend alloc] initWithReason:@"Backend henuz secilmedi."];
        [self reloadBackend];
    }
    return self;
}

- (void)reloadBackend {
    // Once eskisinin tuslarini birak.
    [self.activeBackend releaseAllKeys];
    [self.pressed removeAllObjects];

    NSString *mode = [VeloPrefs stringForKey:VeloPrefBackendMode defaultValue:@"auto"] ?: @"auto";
    id<VeloInputBackend> chosen = nil;
    NSString *reason = nil;

    if ([mode isEqualToString:@"none"]) {
        reason = @"Kullanici backend'i kapatti (mode=none).";
    } else if ([mode isEqualToString:@"bluetooth"]) {
        BluetoothHIDBackend *bt = [[BluetoothHIDBackend alloc] init];
        chosen = bt; // isAvailable NO doner; status bunu durustce gosterir
        reason = [bt lastError];
    } else {
        VeloKeyboardBackendMode kbMode = VeloKeyboardBackendModeAuto;
        if ([mode isEqualToString:@"gamecontroller"]) kbMode = VeloKeyboardBackendModeGameController;
        else if ([mode isEqualToString:@"hid"]) kbMode = VeloKeyboardBackendModeHID;

        KeyboardEventBackend *kb = [[KeyboardEventBackend alloc] initWithMode:kbMode];
        if ([kb isAvailable]) {
            chosen = kb;
        } else {
            reason = [NSString stringWithFormat:@"%@: %@",
                      [kb backendName], [kb lastError] ?: @"prob basarisiz"];
        }
    }

    if (!chosen) {
        chosen = [[UnsupportedBackend alloc] initWithReason:reason ?: @"Desteklenen girdi backend'i bulunamadi."];
    }
    self.activeBackend = chosen;
    NSLog(@"[VELO WASD] Backend secildi: %@ (available=%d) — %@",
          [chosen backendName], [chosen isAvailable], [chosen lastError] ?: @"hata yok");
}

- (NSString *)statusSummary {
    id<VeloInputBackend> b = self.activeBackend;
    NSString *availableText = [b isAvailable] ? @"PROB GECTI (teslimat oyuna bagli)" : @"KULLANILAMAZ";
    return [NSString stringWithFormat:@"%@ | %@%@%@",
            [b backendName], availableText,
            [b lastError] ? [NSString stringWithFormat:@" | %@", [b lastError]] : @"",
            self.pressed.count ? [NSString stringWithFormat:@" | basili: %lu tus", (unsigned long)self.pressed.count] : @""];
}

- (void)keyDown:(VeloKey)key {
    NSNumber *n = @(key);
    if ([self.pressed containsObject:n]) return; // idempotent
    [self.pressed addObject:n];
    [self.activeBackend sendKeyDown:key];
}

- (void)keyUp:(VeloKey)key {
    NSNumber *n = @(key);
    if (![self.pressed containsObject:n]) return;
    [self.pressed removeObject:n];
    [self.activeBackend sendKeyUp:key];
}

- (void)releaseAll {
    // Once engine durumu, sonra backend (backend releaseAllKeys pesinen birakir).
    NSArray<NSNumber *> *snapshot = [self.pressed copy];
    [self.pressed removeAllObjects];
    for (NSNumber *n in snapshot) {
        [self.activeBackend sendKeyUp:(VeloKey)[n integerValue]];
    }
    [self.activeBackend releaseAllKeys];
}

- (BOOL)isKeyPressed:(VeloKey)key { return [self.pressed containsObject:@(key)]; }
- (NSSet<NSNumber *> *)pressedKeys { return [self.pressed copy]; }

@end
