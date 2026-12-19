// BluetoothHIDBackend.m — bkz. .h dosyasindaki durustluk notu.

#import "BluetoothHIDBackend.h"

@interface BluetoothHIDBackend ()
@property (nonatomic, readwrite) VeloInputBackendState state;
@end

@implementation BluetoothHIDBackend

- (instancetype)init {
    self = [super init];
    if (self) _state = VeloInputBackendStateUnavailable;
    return self;
}

- (NSString *)backendName { return @"Bluetooth HID (harici cihaz gerekli)"; }

- (NSArray<NSNumber *> *)supportedKeys { return VeloAllKeys(); }

- (BOOL)isAvailable {
    // iProcess ici Bluetooth HID host taklidi icin kamuya acik API yok.
    return NO;
}

- (NSString *)lastError {
    return @"iOS, surec icinden Bluetooth HID klavye taklidi icin API sunmaz. "
           @"Gercek Bluetooth klavye baglayin veya Game Controller backend'ini kullanin.";
}

- (void)sendKeyDown:(VeloKey)key {
    NSLog(@"[VELO WASD] BluetoothHIDBackend kullanilamaz: %@ tus cozumu yok — %@",
          VeloKeyTitle(key), [self lastError]);
}
- (void)sendKeyUp:(VeloKey)key { /* no-op: gonderilecek bir sey yok */ }
- (void)releaseAllKeys { /* no-op */ }

+ (NSString *)setupInstructions {
    return @"1) Gercek bir Bluetooth klavyeyi iPhone'a eslestirin (Ayarlar > Bluetooth).\n"
           @"2) iOS klavyeyi otomatik tanir; oyun hardware keyboard kullanimini kabul "
           @"ediyorsa tuslar dogrudan calisir.\n"
           @"3) Sanal paneli gizlemek icin VELO WASD ayarlarindan overlay'i kapatin.\n"
           @"Not: Yazilimla sanal Bluetooth klavye taklidi iOS'ta desteklenmez; "
           @"bu nedenle bu backend bilerek kullanilamaz raporlar.";
}

@end
