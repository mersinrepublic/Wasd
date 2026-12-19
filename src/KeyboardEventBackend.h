// KeyboardEventBackend.h
//
// Iki alt yol sunar (mod ile secilir):
//
//  1) GameController (kamuya acik, gercek yol):
//     iOS 14+ GCVirtualController; WASD -> DPad, SPACE -> ButtonA,
//     SHIFT -> LeftShoulder, E -> ButtonX, F -> ButtonY eslemesiyle
//     sanal gamepad durumu yazar. GameController kullanan oyunlar
//     bunu gercek girdi gibi okur. Roblox iOS'un GCVirtualController'i
//     kabul edip etmedigi DOGRULANMADI (bkz. docs/COMPATIBILITY.md).
//
//  2) HID (ozel/calisma zamani probu, DOGRULANMADI):
//     IOHIDEventSystem sembolleri calisma aninda dlsym ile cozulur;
//     cozulemzse backend kullanilamaz raporlar. Cozulurse bile
//     BackBoardServices'in uygulama surecinden gelen olayi dusurmesi
//     olasiligi yuksektir; teslimat DOGRULANAMAZ ve "Available"
//     ifadesi yalnizca probun gectigini bildirir.
//
// UIKit dokunmasi != klavye girdisi. Bu sinif sahte UIPress/UIEvent
// uretmez; cunku uretirse bile oyunlarin (ozellikle C++ tabanli
// istemcilerin) bunu donanim klavyesi gibi okumasi beklenemez ve
// boyle bir "calisma" iddiasi kanitlanamaz.

#import "InputBackend.h"

typedef NS_ENUM(NSInteger, VeloKeyboardBackendMode) {
    VeloKeyboardBackendModeAuto = 0,          ///< Once GC, olmazsa HID probu
    VeloKeyboardBackendModeGameController,    ///< Yalnizca GCVirtualController
    VeloKeyboardBackendModeHID                ///< Yalnizca IOHIDEvent probu
};

@interface KeyboardEventBackend : NSObject <VeloInputBackend>

@property (nonatomic, readonly) VeloKeyboardBackendMode mode;

/// GC alt yolunun gercekten bagli olup olmadigi (prob sonucu).
@property (nonatomic, readonly) BOOL gameControllerConnected;

/// HID alt yolunun sembol/client probu sonucu.
@property (nonatomic, readonly) BOOL hidProbePassed;

- (instancetype)initWithMode:(VeloKeyboardBackendMode)mode;

@end
