// VeloOverlay.h — overlay penceresi ve tuslarin yonetimi.
#import <Foundation/Foundation.h>
#import <CoreGraphics/CoreGraphics.h>
@class VeloKeyEngine;

@interface VeloOverlayManager : NSObject

@property (nonatomic, strong, readonly) VeloKeyEngine *engine;
@property (nonatomic, copy, readonly) NSString *activeProfile; // general|roblox|<ozel>
@property (nonatomic, readonly) BOOL isRobloxApp;
@property (nonatomic, readonly) BOOL editMode;

+ (instancetype)sharedManager;

/// Kullanici uygulamasi icin overlay penceresini kurar (idempotent).
/// Uygulama sahnesi henuz hazir degilse sessizce tekrar dener;
/// basarisizlik hata olarak yansir (isInstalled=NO) ve gunluge dusurulur.
- (void)installIfNeeded;
- (BOOL)isInstalled;

- (void)refreshFromPrefs;
- (void)setActiveProfile:(NSString *)profile;
- (void)setEditMode:(BOOL)editMode;
- (void)resetPositionsForActiveProfile;
- (void)showSettings;
- (void)settingsDidDismiss;

// Asagidakiler tus tutamaclarindan cagrilir (ic kullanim).
- (void)keyDidMove:(NSInteger)key toCenter:(CGPoint)center;
- (void)handleDidMoveToCenter:(CGPoint)center;
- (void)savePositions;
- (void)rootViewBoundsChanged:(CGSize)newSize;

@end
