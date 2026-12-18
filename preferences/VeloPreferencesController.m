// VeloPreferencesController.m
// Root.plist'teki PSSwitchCell/PSSliderCell/PSLinkListCell specifier'lari
// degerleri dogrudan com.velo.wasd CFPreferences alanina yazar.
// Not: Degisikliklerin oyun icinde etkili olmasi icin tweak
// uygulamayi/uygulamayi yeniden baslattiginizda (veya on plana
// geldiginde) tercihleri yeniden okur; asagidaki dugmeler Darwin
// bildirimi yayinlayarak ayni sureci hizlandirir.

#import "VeloPreferencesController.h"
#import <CoreFoundation/CoreFoundation.h>

static NSString * const VeloDomainName = @"com.velo.wasd";
static NSString * const VeloChangedName = @"com.velo.wasd/prefsChanged";

@interface VeloPreferencesController ()
- (void)postChanged;
@end

@implementation VeloPreferencesController

- (NSArray *)specifiers {
    return [self loadSpecifiersFromPlistName:@"Root" target:self];
}

- (void)postChanged {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)VeloChangedName,
                                         NULL, NULL, YES);
}

- (void)openGuide {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"VELO WASD — Rehber"
                                                               message:@"Kurulum: DEB'i Sileo ile kurun, uygulamayi yeniden baslatin.\n\n"
                                                                       @"Panel: VELO tutamacina dokunun.\n"
                                                                       @"Surukleme: tusu 0.45 sn basili tutun veya duzen modunu acin.\n\n"
                                                                       @"Onemli: 'PROB GECTI' girdinin kabul edildigi anlamina gelmez. "
                                                                       @"Roblox destegi cihazda dogrulanmadi (bkz. docs/COMPATIBILITY.md).\n\n"
                                                                       @"Kaldirma: Sileo > VELO WASD > Kaldir, ardindan respring. "
                                                                       @"Ayrica docs/INSTALL.md'ye bakin."
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Tamam" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
    [self postChanged];
}

- (void)resetDefaults {
    NSArray<NSString *> *keys = @[
        @"veloEnabled", @"veloOverlayVisible", @"veloKeySize", @"veloOpacity",
        @"veloPrefSpacing", @"veloBackendMode", @"veloActiveProfile", @"veloCustomProfiles",
        @"veloEditMode",
        @"veloProfile.general.enabledKeys", @"veloProfile.general.positions",
        @"veloProfile.roblox.enabledKeys", @"veloProfile.roblox.positions"
    ];
    for (NSString *k in keys) {
        CFPreferencesSetAppValue((__bridge CFStringRef)k, NULL,
                                 (__bridge CFStringRef)VeloDomainName);
    }
    CFPreferencesAppSynchronize((__bridge CFStringRef)VeloDomainName);
    [self postChanged];

    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Sifirlandi"
                                                               message:@"VELO WASD tercihleri varsayilanlara dondu."
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Tamam" style:UIAlertActionStyleDefault handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
