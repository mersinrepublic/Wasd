// VeloPrefs.h
// VELO WASD — kalici ayarlar (CFPreferences, alan: com.velo.wasd).
//
// Neden CFPreferences domain'i?
// Tweak (uygulama sureci) ve PreferenceLoader paneli (Settings sureci)
// standardUserDefaults ile ayni alana bakmaz. CFPreferences'in uygulama
// alani cfprefsd uzerinden surecler arasi paylasilir; tweak dunyasinda
// tercihlerin dogru yeri budur. degerler Dropbox/agn vs. iletmez, ag yok.

#import <Foundation/Foundation.h>

NS_ASSUME_NONNULL_BEGIN

extern NSString * const VeloPrefsDomain;
extern NSString * const VeloPrefsChangedNotification; // Darwin bildirimi

// Anahtarlar
extern NSString * const VeloPrefEnabled;          // BOOL,  varsayilan YES
extern NSString * const VeloPrefOverlayVisible;   // BOOL,  varsayilan YES
extern NSString * const VeloPrefKeySize;          // double, varsayilan 64
extern NSString * const VeloPrefOpacity;          // double, varsayilan 0.55
extern NSString * const VeloPrefSpacing;          // double, varsayilan 12
extern NSString * const VeloPrefBackendMode;      // NSString: auto|gamecontroller|hid|bluetooth|none
extern NSString * const VeloPrefActiveProfile;    // NSString: general|roblox|<ozel>
extern NSString * const VeloPrefCustomProfiles;   // NSArray<NSString *>
extern NSString * const VeloPrefEditMode;         // BOOL, varsayilan NO

@interface VeloPrefs : NSObject

+ (BOOL)boolForKey:(NSString *)key defaultValue:(BOOL)def;
+ (double)doubleForKey:(NSString *)key defaultValue:(double)def;
+ (nullable NSString *)stringForKey:(NSString *)key defaultValue:(nullable NSString *)def;

+ (void)setBool:(BOOL)value forKey:(NSString *)key;
+ (void)setDouble:(double)value forKey:(NSString *)key;
+ (void)setString:(nullable NSString *)value forKey:(NSString *)key;
+ (void)setObject:(nullable id)value forKey:(NSString *)key;

/// Darwin bildirimi yayinlar (ayni surec + tercihen diger surecler dinler).
+ (void)notifyChanged;

/// Profil anahtarlari
+ (NSString *)enabledKeysKeyForProfile:(NSString *)profile;
+ (NSString *)positionsKeyForProfile:(NSString *)profile;

+ (NSArray<NSNumber *> *)enabledKeysForProfile:(NSString *)profile;
+ (void)setEnabledKeys:(NSArray<NSNumber *> *)keys forProfile:(NSString *)profile;

/// title -> @{@"x": NSNumber(0..1), @"y": NSNumber(0..1)} (normalize merkez)
+ (NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *)positionsForProfile:(NSString *)profile;
+ (void)setPositions:(NSDictionary<NSString *, NSDictionary<NSString *, NSNumber *> *> *)positions
          forProfile:(NSString *)profile;

+ (NSArray<NSString *> *)customProfileNames;
+ (BOOL)addCustomProfileNamed:(NSString *)name;
+ (void)removeCustomProfileNamed:(NSString *)name;

/// Bilinen tum anahtarlari siler (bkz. INSTALL.md'deki "sifirlama" adimlari).
+ (void)resetAllKnownKeys;

/// JSON'a aktarilabilir sozluk (disari aktarma)
+ (NSDictionary *)exportableSettings;
+ (BOOL)importSettingsFromDictionary:(NSDictionary *)dict error:(NSString * _Nullable * _Nullable)error;

+ (NSString *)sanitizedProfileName:(NSString *)name;

@end

NS_ASSUME_NONNULL_END
