// VeloPrefs.m

#import "VeloPrefs.h"
#import <CoreFoundation/CoreFoundation.h>

NSString * const VeloPrefsDomain = @"com.velo.wasd";
NSString * const VeloPrefsChangedNotification = @"com.velo.wasd/prefsChanged";

NSString * const VeloPrefEnabled = @"veloEnabled";
NSString * const VeloPrefOverlayVisible = @"veloOverlayVisible";
NSString * const VeloPrefKeySize = @"veloKeySize";
NSString * const VeloPrefOpacity = @"veloOpacity";
NSString * const VeloPrefSpacing = @"veloPrefSpacing";
NSString * const VeloPrefBackendMode = @"veloBackendMode";
NSString * const VeloPrefActiveProfile = @"veloActiveProfile";
NSString * const VeloPrefCustomProfiles = @"veloCustomProfiles";
NSString * const VeloPrefEditMode = @"veloEditMode";

@interface VeloPrefs ()
+ (void)synchronize;
@end

@implementation VeloPrefs

+ (void)synchronize {
    CFPreferencesAppSynchronize((__bridge CFStringRef)VeloPrefsDomain);
}

+ (id)copyValueForKey:(NSString *)key {
    CFStringRef cfKey = (__bridge CFStringRef)key;
    CFStringRef cfDomain = (__bridge CFStringRef)VeloPrefsDomain;
    return (__bridge_transfer id)CFPreferencesCopyAppValue(cfKey, cfDomain);
}

+ (BOOL)boolForKey:(NSString *)key defaultValue:(BOOL)def {
    id v = [self copyValueForKey:key];
    if ([v isKindOfClass:[NSNumber class]]) return [v boolValue];
    return def;
}

+ (double)doubleForKey:(NSString *)key defaultValue:(double)def {
    id v = [self copyValueForKey:key];
    if ([v isKindOfClass:[NSNumber class]]) return [v doubleValue];
    return def;
}

+ (NSString *)stringForKey:(NSString *)key defaultValue:(NSString *)def {
    id v = [self copyValueForKey:key];
    if ([v isKindOfClass:[NSString class]]) return v;
    return def;
}

+ (void)setObject:(id)value forKey:(NSString *)key {
    CFStringRef cfKey = (__bridge CFStringRef)key;
    CFStringRef cfDomain = (__bridge CFStringRef)VeloPrefsDomain;
    if (value == nil) {
        CFPreferencesSetAppValue(cfKey, NULL, cfDomain);
    } else {
        CFPreferencesSetAppValue(cfKey, (__bridge CFPropertyListRef)value, cfDomain);
    }
    [self synchronize];
}

+ (void)setBool:(BOOL)value forKey:(NSString *)key { [self setObject:@(value) forKey:key]; }
+ (void)setDouble:(double)value forKey:(NSString *)key { [self setObject:@(value) forKey:key]; }
+ (void)setString:(NSString *)value forKey:(NSString *)key { [self setObject:value forKey:key]; }

+ (void)notifyChanged {
    CFNotificationCenterPostNotification(CFNotificationCenterGetDarwinNotifyCenter(),
                                         (__bridge CFStringRef)VeloPrefsChangedNotification,
                                         NULL, NULL, YES);
}

#pragma mark - Profil anahtarlari

+ (NSString *)sanitizedProfileName:(NSString *)name {
    if (![name isKindOfClass:[NSString class]]) return @"general";
    NSMutableString *out = [NSMutableString string];
    for (NSUInteger i = 0; i < MIN(name.length, (NSUInteger)24); i++) {
        unichar c = [name characterAtIndex:i];
        BOOL ok = (c >= 'a' && c <= 'z') || (c >= 'A' && c <= 'Z') ||
                  (c >= '0' && c <= '9') || c == '_' || c == '-';
        [out appendString: ok ? [NSString stringWithCharacters:&c length:1] : @"_"];
    }
    if (out.length == 0) return @"general";
    return [out copy];
}

+ (NSString *)enabledKeysKeyForProfile:(NSString *)profile {
    return [NSString stringWithFormat:@"veloProfile.%@.enabledKeys", [self sanitizedProfileName:profile]];
}

+ (NSString *)positionsKeyForProfile:(NSString *)profile {
    return [NSString stringWithFormat:@"veloProfile.%@.positions", [self sanitizedProfileName:profile]];
}

+ (NSArray<NSNumber *> *)enabledKeysForProfile:(NSString *)profile {
    id v = [self copyValueForKey:[self enabledKeysKeyForProfile:profile]];
    if ([v isKindOfClass:[NSArray class]]) {
        NSMutableArray *result = [NSMutableArray array];
        for (id item in (NSArray *)v) {
            if ([item isKindOfClass:[NSNumber class]]) {
                NSInteger n = [item integerValue];
                if (n >= 0 && n < 8) [result addObject:@(n)]; // VeloKeyCount = 8
            }
        }
        if (result.count > 0) return [result copy];
    }
    // Varsayilan: tum tuslar etkin.
    NSMutableArray *all = [NSMutableArray array];
    for (NSInteger i = 0; i < 8; i++) [all addObject:@(i)];
    return [all copy];
}

+ (void)setEnabledKeys:(NSArray<NSNumber *> *)keys forProfile:(NSString *)profile {
    [self setObject:keys forKey:[self enabledKeysKeyForProfile:profile]];
}

+ (NSDictionary *)positionsForProfile:(NSString *)profile {
    id v = [self copyValueForKey:[self positionsKeyForProfile:profile]];
    if ([v isKindOfClass:[NSDictionary class]]) return v;
    return @{};
}

+ (void)setPositions:(NSDictionary *)positions forProfile:(NSString *)profile {
    [self setObject:positions ?: @{} forKey:[self positionsKeyForProfile:profile]];
}

+ (NSArray<NSString *> *)customProfileNames {
    id v = [self copyValueForKey:VeloPrefCustomProfiles];
    if ([v isKindOfClass:[NSArray class]]) {
        NSMutableArray *r = [NSMutableArray array];
        for (id s in (NSArray *)v) if ([s isKindOfClass:[NSString class]]) [r addObject:s];
        return [r copy];
    }
    return @[];
}

+ (BOOL)addCustomProfileNamed:(NSString *)name {
    NSString *clean = [self sanitizedProfileName:name];
    if ([clean isEqualToString:@"general"] || [clean isEqualToString:@"roblox"]) return NO;
    NSMutableArray *list = [[self customProfileNames] mutableCopy];
    if ([list containsObject:clean]) return NO;
    [list addObject:clean];
    [self setObject:[list copy] forKey:VeloPrefCustomProfiles];
    return YES;
}

+ (void)removeCustomProfileNamed:(NSString *)name {
    NSString *clean = [self sanitizedProfileName:name];
    NSMutableArray *list = [[self customProfileNames] mutableCopy];
    [list removeObject:clean];
    [self setObject:[list copy] forKey:VeloPrefCustomProfiles];
    [self setObject:nil forKey:[self enabledKeysKeyForProfile:clean]];
    [self setObject:nil forKey:[self positionsKeyForProfile:clean]];
}

#pragma mark - Sifirlama / aktarim

+ (void)resetAllKnownKeys {
    NSMutableArray<NSString *> *keys = [@[
        VeloPrefEnabled, VeloPrefOverlayVisible, VeloPrefKeySize, VeloPrefOpacity,
        VeloPrefSpacing, VeloPrefBackendMode, VeloPrefActiveProfile, VeloPrefCustomProfiles,
        VeloPrefEditMode
    ] mutableCopy];
    [keys addObject:[self enabledKeysKeyForProfile:@"general"]];
    [keys addObject:[self positionsKeyForProfile:@"general"]];
    [keys addObject:[self enabledKeysKeyForProfile:@"roblox"]];
    [keys addObject:[self positionsKeyForProfile:@"roblox"]];
    for (NSString *p in [self customProfileNames]) {
        [keys addObject:[self enabledKeysKeyForProfile:p]];
        [keys addObject:[self positionsKeyForProfile:p]];
    }
    for (NSString *k in keys) [self setObject:nil forKey:k];
    [self notifyChanged];
}

+ (NSDictionary *)exportableSettings {
    NSMutableDictionary *out = [NSMutableDictionary dictionary];
    NSArray<NSString *> *profiles = [@[@"general", @"roblox"] arrayByAddingObjectsFromArray:[self customProfileNames]];
    for (NSString *p in profiles) {
        out[[self enabledKeysKeyForProfile:p]] = [self enabledKeysForProfile:p];
        NSDictionary *pos = [self positionsForProfile:p];
        if (pos.count > 0) out[[self positionsKeyForProfile:p]] = pos;
    }
    out[VeloPrefCustomProfiles] = [self customProfileNames];
    out[VeloPrefKeySize] = @([self doubleForKey:VeloPrefKeySize defaultValue:64]);
    out[VeloPrefOpacity] = @([self doubleForKey:VeloPrefOpacity defaultValue:0.55]);
    out[VeloPrefSpacing] = @([self doubleForKey:VeloPrefSpacing defaultValue:12]);
    out[VeloPrefBackendMode] = [self stringForKey:VeloPrefBackendMode defaultValue:@"auto"] ?: @"auto";
    return [out copy];
}

+ (BOOL)importSettingsFromDictionary:(NSDictionary *)dict error:(NSString **)error {
    if (![dict isKindOfClass:[NSDictionary class]]) {
        if (error) *error = @"Aktarilan veri bir sozluk (JSON nesnesi) degil.";
        return NO;
    }
    NSArray<NSString *> *allowedPrefixes = @[@"veloProfile.", @"veloKeySize", @"veloOpacity",
                                             @"veloPrefSpacing", @"veloBackendMode", @"veloCustomProfiles"];
    for (id k in dict) {
        if (![k isKindOfClass:[NSString class]]) continue;
        NSString *key = (NSString *)k;
        BOOL allowed = NO;
        for (NSString *prefix in allowedPrefixes) {
            if ([key hasPrefix:prefix]) { allowed = YES; break; }
        }
        if (!allowed) continue;
        id value = dict[key];
        // Yalnizca plist/CF tipleri kabul edilir.
        if ([value isKindOfClass:[NSString class]] || [value isKindOfClass:[NSNumber class]] ||
            [value isKindOfClass:[NSArray class]] || [value isKindOfClass:[NSDictionary class]] ||
            [value isKindOfClass:[NSDate class]] || [value isKindOfClass:[NSData class]]) {
            [self setObject:value forKey:key];
        }
    }
    [self notifyChanged];
    return YES;
}

@end
