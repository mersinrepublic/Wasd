// Tweak.xm — VELO WASD giris noktasi.
// Bilincli olarak hicbir %hook kullanilmaz: ctor yalnizca uygun
// uygulamalarda yoneticiyi kurar; overlay'in kendisi UIKit'in
// sahne/bildirim yasam dongulusune baglanir. Boylece oyunun koduna
// hicbir mudahale olmaz (bkz. README "Güvenlik").

#import <UIKit/UIKit.h>
#import "VeloOverlay.h"
#import "VeloPrefs.h"

%ctor {
    @autoreleasepool {
        NSString *bundleID = [NSBundle mainBundle].bundleIdentifier ?: @"";

        // Sistem uygulamalarina (SpringBoard, Ayarlar, ...) enjekte
        // edilmez; guvenlik ve kararlilik icin bilincli tercih.
        if ([bundleID hasPrefix:@"com.apple."]) {
            return;
        }
        // "veloEnabled" kapaliyken tweak hic kurulmaz (tekrar acmak icin
        // PreferenceLoader panelinden veya dokumandaki yolla acip
        // uygulamayi yeniden baslatin).
        if (![VeloPrefs boolForKey:VeloPrefEnabled defaultValue:YES]) {
            NSLog(@"[VELO WASD] veloEnabled=NO oldugu icin %@ icinde kurulmadi.", bundleID);
            return;
        }

        NSLog(@"[VELO WASD] %@ icinde yuklendi.", bundleID);
        dispatch_async(dispatch_get_main_queue(), ^{
            [[VeloOverlayManager sharedManager] installIfNeeded];
        });
        // Sahne henuz hazir degilse kisa araliklarla tekrar dene.
        for (int delay = 1; delay <= 3; delay++) {
            dispatch_after(dispatch_time(DISPATCH_TIME_NOW, (int64_t)(delay * NSEC_PER_SEC)),
                           dispatch_get_main_queue(), ^{
                               [[VeloOverlayManager sharedManager] installIfNeeded];
                           });
        }
    }
}
