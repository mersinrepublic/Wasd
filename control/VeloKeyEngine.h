// VeloKeyEngine.h — basili tus durumunu ve backend secimini yoneten motor.
// Tum metotlar ana thread'den cagrilmalidir (overlay UIKit bileşenleri).

#import <Foundation/Foundation.h>
#import "InputBackend.h"

@interface VeloKeyEngine : NSObject

/// Secili backend (asla nil degil; secilemezse UnsupportedBackend).
@property (nonatomic, strong, readonly) id<VeloInputBackend> activeBackend;

/// veloBackendMode tercihine gore backend'i yeniden secer.
/// "auto": GC probu, olmazsa HID probu, olmazsa Unsupported.
/// "gamecontroller": yalnizca GC. "hid": yalnizca HID probu.
/// "bluetooth": BluetoothHIDBackend (bilerek unavailable raporlar).
/// "none": UnsupportedBackend.
- (void)reloadBackend;

/// Ayarlar paneli / gunluk icin tek satirlik durust durum ozeti.
- (NSString *)statusSummary;

- (void)keyDown:(VeloKey)key;
- (void)keyUp:(VeloKey)key;
- (void)releaseAll;
- (BOOL)isKeyPressed:(VeloKey)key;
- (NSSet<NSNumber *> *)pressedKeys;

@end
