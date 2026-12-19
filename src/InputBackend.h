// InputBackend.h
// VELO WASD — girdi backend arayuzu ve tus/hid tanimlari.
//
// ONEMLI TEKNIK GERCEK: UIKit dokunma olaylari otomatik olarak gercek
// donanim klavye girdisine donusmez. Bir backend "Available" ise bile
// bu, genel olarak yalnizca probun basarili oldugu anlamina gelir;
// girdinin belirli bir oyunda kabul edildigi ayrica dogrulanmalidir.

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

/// Sanal tuslar. Diziliş her yerde bu sirayla kullanilir.
typedef NS_ENUM(NSInteger, VeloKey) {
    VeloKeyW = 0,
    VeloKeyA,
    VeloKeyS,
    VeloKeyD,
    VeloKeySpace,
    VeloKeyShift,
    VeloKeyE,
    VeloKeyF,
    VeloKeyCount
};

typedef NS_ENUM(NSInteger, VeloInputBackendState) {
    VeloInputBackendStateUnavailable = 0,
    VeloInputBackendStateProbing,
    VeloInputBackendStateAvailable, ///< Prob gecti; teslimat oyuna gore degisken.
    VeloInputBackendStateActive,    ///< Secildi ve kullanima hazir.
    VeloInputBackendStateFailed
};

NSString *VeloKeyTitle(VeloKey key);

/// USB HID "Keyboard/Keypad" usage ID'si (usage page 0x07).
/// W=0x1A A=0x04 S=0x16 D=0x07 Space=0x2C LShift=0xE1 E=0x08 F=0x09
NSInteger VeloKeyHIDUsage(VeloKey key);

@protocol VeloInputBackend <NSObject>

@property (nonatomic, readonly) VeloInputBackendState state;

/// Insan okur durum etiketi (UI/gunluk icin).
- (NSString *)backendName;

/// Bu backend'in *destekledigini iddia ettigi* tuslar (NSNumber VeloKey).
/// Secilebilirlik icin ayrica -isAvailable da saglanmalidir.
- (NSArray<NSNumber *> *)supportedKeys;

/// Yan etkisi olmadan (gercek tus gondermeden) uygunlugu yoklar.
/// Basitce sinif/varlik kontrolu yapan veya sembol cozmeden "evet"
/// donen bir uygulama bu protokole uygun sayilmaz.
- (BOOL)isAvailable;

/// Tus basili (down). Tekrar cagrilirsa idempotent olmalidir.
- (void)sendKeyDown:(VeloKey)key;

/// Tus birakildi (up). Basili olmayan tusta zararsizdir.
- (void)sendKeyUp:(VeloKey)key;

/// Tum tuslari birak. Profil degisimi / gizleme / devre disi durumunda cagrilir.
- (void)releaseAllKeys;

/// Son hata aciklamasi; yoksa nil.
- (nullable NSString *)lastError;

@end

/// Tum sanal tuslarin listesi (NSNumber olarak).
NSArray<NSNumber *> *VeloAllKeys(void);

NS_ASSUME_NONNULL_END
