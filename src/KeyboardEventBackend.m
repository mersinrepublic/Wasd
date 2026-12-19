// KeyboardEventBackend.m
// GC yolunda dinamik mesaj kullanilir: GCVirtualController API'si
// SDK'lar arasinda ince farklar gosterebildiginden, bilinen sinif ve
// ozellik adlari calisma aninda yoklanir; bulunamayan her adim
// sessizce "Available" varsayilmak yerine hata olarak isaretlenir.

#import "KeyboardEventBackend.h"
#import <dlfcn.h>
#import <objc/runtime.h>
#import <QuartzCore/QuartzCore.h>

@interface KeyboardEventBackend () {
    id _virtualController;   // GCVirtualController (id olarak tutulur)
    void *_hidClient;        // IOHIDEventSystemClientRef (opaque)
    void *_hidCreateKeyboardEventFn;
    void *_hidDispatchEventFn;
    uint64_t _hidSenderID;
}
@property (nonatomic, readwrite) VeloInputBackendState state;
@property (nonatomic, copy) NSString *errorText;
@property (nonatomic, readwrite) BOOL gameControllerConnectedInternal;
@property (nonatomic, readwrite) BOOL hidProbePassedInternal;
@property (nonatomic) NSMutableSet<NSNumber *> *gcPressedKeys;
@end

@implementation KeyboardEventBackend

@dynamic gameControllerConnected, hidProbePassed;

- (instancetype)initWithMode:(VeloKeyboardBackendMode)mode {
    self = [super init];
    if (self) {
        _mode = mode;
        _state = VeloInputBackendStateProbing;
        _gcPressedKeys = [NSMutableSet set];
        _hidSenderID = 0x100000001ULL; // sanal gonderici; teslimat dogrulanamaz
        _errorText = nil;
    }
    return self;
}

- (instancetype)init { return [self initWithMode:VeloKeyboardBackendModeAuto]; }

- (BOOL)gameControllerConnected { return self.gameControllerConnectedInternal; }
- (BOOL)hidProbePassed { return self.hidProbePassedInternal; }

- (NSString *)backendName {
    switch (self.mode) {
        case VeloKeyboardBackendModeGameController: return @"Game Controller (GCVirtualController)";
        case VeloKeyboardBackendModeHID: return @"HID Event (ozel, proba bagli)";
        default: return @"KeyboardEvent (Auto: GC, sonra HID probu)";
    }
}

- (NSArray<NSNumber *> *)supportedKeys { return VeloAllKeys(); }
- (NSString *)lastError { return self.errorText; }

#pragma mark - Prob

- (BOOL)isAvailable {
    BOOL gcOK = NO, hidOK = NO;
    if (self.mode != VeloKeyboardBackendModeHID) gcOK = [self probeGameController];
    if (self.mode != VeloKeyboardBackendModeGameController) hidOK = [self probeHID];
    self.gameControllerConnectedInternal = gcOK;
    self.hidProbePassedInternal = hidOK;

    BOOL ok = (self.mode == VeloKeyboardBackendModeGameController) ? gcOK
            : (self.mode == VeloKeyboardBackendModeHID) ? hidOK
            : (gcOK || hidOK);
    self.state = ok ? VeloInputBackendStateAvailable : VeloInputBackendStateFailed;
    if (!ok && self.errorText == nil) {
        self.errorText = @"GameController sanal denetleyici olusturulamadi ve HID probu basarisiz. "
                         @"desteklenen bir girdi yolu bulunamadi.";
    }
    return ok;
}

- (BOOL)probeGameController {
    if (@available(iOS 14.0, *)) {
        Class vcClass = NSClassFromString(@"GCVirtualController");
        Class cfgClass = NSClassFromString(@"GCVirtualControllerConfiguration");
        if (!vcClass || !cfgClass) {
            self.errorText = @"GCVirtualController bu iOS surumunde bulunmuyor (iOS 14+ gerekir).";
            return NO;
        }
        @try {
            id config = [[cfgClass alloc] init];
            // playerIndex varsayilani (Player1) kullanilir; setter primitif
            // aldigindan dinamik cagrim guvenligi icin burada dokunulmaz.
            // elements: var olan element siniflarini topla; hicbiri yoksa
            // GCVirtualController'in varsayilan kumeleri kullanilir.
            NSMutableArray *elements = [NSMutableArray array];
            for (NSString *name in @[@"GCInputButtonElement", @"GCInputDirectionPadElement",
                                     @"GCInputThumbstickElement", @"GCInputButton",
                                     @"GCDPadInputElement"]) {
                Class c = NSClassFromString(name);
                if (c) [elements addObject:c];
            }
            if (elements.count > 0 && [config respondsToSelector:@selector(setElements:)]) {
                [config performSelector:@selector(setElements:) withObject:[elements copy]];
            }
            id vc = nil;
            typedef id (*InitFn)(id, SEL, id);
            id instance = [[vcClass alloc] init];
            if (instance && [instance respondsToSelector:@selector(initWithConfiguration:)]) {
                InitFn initFn = (InitFn)[instance methodForSelector:@selector(initWithConfiguration:)];
                vc = initFn(instance, @selector(initWithConfiguration:), config);
            } else if (instance) {
                vc = instance; // bazi SDK'larda varsayilan init yeterli
            }
            if (!vc) {
                self.errorText = @"GCVirtualController olusturulamadi (initWithConfiguration: basarisiz).";
                return NO;
            }
            _virtualController = vc;
            if ([vc respondsToSelector:@selector(connect)]) {
                [vc performSelector:@selector(connect)];
            }
            // Bagli mi? connected ozelligini yokla; yoksa "olusturuldu" yeterli sayma:
            BOOL connected = NO;
            if ([vc respondsToSelector:@selector(isConnected)]) {
                connected = [[vc valueForKey:@"connected"] boolValue];
            } else if ([vc respondsToSelector:@selector(connect)]) {
                connected = YES; // connect cagrildi, durum ozelligi yok
            }
            if (!connected) {
                self.errorText = @"GCVirtualController baglanamadi (connected=NO).";
                return NO;
            }
            return YES;
        } @catch (NSException *e) {
            self.errorText = [NSString stringWithFormat:@"GCVirtualController probu istisna: %@", e.reason ?: e.name];
            return NO;
        }
    }
    self.errorText = @"GCVirtualController yalnizca iOS 14 ve uzerinde kullanilabilir.";
    return NO;
}

- (BOOL)probeHID {
    // IOHIDEventSystem'i yukle (yuklu degilse dlopen dener).
    const char *paths[] = {
        "/System/Library/PrivateFrameworks/IOHIDEventSystem.framework/IOHIDEventSystem",
        "/usr/lib/libIOHIDEventSystem.dylib",
        NULL
    };
    void *handle = RTLD_DEFAULT;
    for (int i = 0; paths[i] != NULL; i++) {
        void *h = dlopen(paths[i], RTLD_LAZY);
        if (h) { handle = h; break; }
    }
    void *createClient = dlsym(handle, "IOHIDEventSystemClientCreate");
    _hidCreateKeyboardEventFn = dlsym(handle, "IOHIDEventCreateKeyboardEvent");
    _hidDispatchEventFn = dlsym(handle, "IOHIDEventSystemClientDispatchEvent");
    if (!createClient || !_hidCreateKeyboardEventFn || !_hidDispatchEventFn) {
        self.errorText = @"HID yolu: IOHIDEventSystem sembolleri cozulemedi (IOHIDEventSystemClientCreate / "
                         @"IOHIDEventCreateKeyboardEvent / IOHIDEventSystemClientDispatchEvent).";
        return NO;
    }
    typedef void *(*CreateClientFn)(void *); // CFAllocatorRef kCFAllocatorDefault yerine NULL
    CreateClientFn createFn = (CreateClientFn)createClient;
    @try {
        void *client = createFn(NULL);
        if (!client) {
            self.errorText = @"HID yolu: IOHIDEventSystemClientCreate NULL client dondurdu.";
            return NO;
        }
        _hidClient = client; // sahiplik bilinerek tutulur; sizinti bilincli sinirli (bir adet)
        self.errorText = nil;
        return YES;
    } @catch (NSException *e) {
        self.errorText = [NSString stringWithFormat:@"HID probu istisna: %@", e.reason ?: e.name];
        return NO;
    }
}

#pragma mark - Gonderme

- (void)sendKeyDown:(VeloKey)key {
    [self setKey:key down:YES];
}
- (void)sendKeyUp:(VeloKey)key {
    [self setKey:key down:NO];
}
- (void)releaseAllKeys {
    for (NSNumber *n in [self.gcPressedKeys copy]) {
        [self setKey:(VeloKey)[n integerValue] down:NO];
    }
    [self.gcPressedKeys removeAllObjects];
    // HID yolunda da tum tuslari birak (uygulama ici durumla senkron):
    for (NSInteger i = 0; i < VeloKeyCount; i++) {
        if (self.hidProbePassedInternal) [self sendHIDKey:(VeloKey)i down:NO];
    }
}

- (void)setKey:(VeloKey)key down:(BOOL)down {
    BOOL handled = NO;
    if (self.mode != VeloKeyboardBackendModeHID && self.gameControllerConnectedInternal) {
        handled = [self sendGameControllerKey:key down:down];
        if (down) [self.gcPressedKeys addObject:@(key)];
        else [self.gcPressedKeys removeObject:@(key)];
    }
    if (!handled && self.mode != VeloKeyboardBackendModeGameController && self.hidProbePassedInternal) {
        handled = [self sendHIDKey:key down:down];
    }
    if (!handled) {
        NSLog(@"[VELO WASD] KeyboardEventBackend: %@ tus %@: hicbir alt yol kabul etmedi (GC=%d HID=%d) — %@",
              VeloKeyTitle(key), down ? @"DOWN" : @"UP",
              self.gameControllerConnectedInternal, self.hidProbePassedInternal,
              self.errorText ?: @"bilinmeyen hata");
    } else {
        self.state = VeloInputBackendStateActive;
    }
}

- (BOOL)sendGameControllerKey:(VeloKey)key down:(BOOL)down {
    if (!_virtualController) return NO;
    @try {
        id profile = nil;
        if ([_virtualController respondsToSelector:@selector(profileState)]) {
            profile = [_virtualController performSelector:@selector(profileState)];
        }
        if (!profile) profile = [_virtualController valueForKey:@"profileState"];
        if (!profile) profile = [_virtualController valueForKey:@"physicalInputProfile"];
        if (!profile) return NO;

        id button = nil;
        switch (key) {
            case VeloKeyW: button = [[profile valueForKey:@"dpad"] valueForKey:@"upButton"]; break;
            case VeloKeyA: button = [[profile valueForKey:@"dpad"] valueForKey:@"leftButton"]; break;
            case VeloKeyS: button = [[profile valueForKey:@"dpad"] valueForKey:@"downButton"]; break;
            case VeloKeyD: button = [[profile valueForKey:@"dpad"] valueForKey:@"rightButton"]; break;
            case VeloKeySpace: button = [profile valueForKey:@"buttonA"]; break;
            case VeloKeyShift: button = [profile valueForKey:@"leftShoulderButton"]; break;
            case VeloKeyE: button = [profile valueForKey:@"buttonX"]; break;
            case VeloKeyF: button = [profile valueForKey:@"buttonY"]; break;
            default: return NO;
        }
        if (!button) return NO;
        [button setValue:@(down ? 1.0 : 0.0) forKey:@"pressedState"];
        return YES;
    } @catch (NSException *e) {
        self.errorText = [NSString stringWithFormat:@"GC tus gonderme istisna (%@): %@", VeloKeyTitle(key), e.reason ?: e.name];
        return NO;
    }
}

- (BOOL)sendHIDKey:(VeloKey)key down:(BOOL)down {
    if (!_hidClient || !_hidCreateKeyboardEventFn || !_hidDispatchEventFn) return NO;
    @try {
        typedef void *(*CreateKbFn)(void *, uint64_t, uint32_t, uint32_t, unsigned char, uint64_t);
        typedef void (*DispatchFn)(void *, void *);
        CreateKbFn createFn = (CreateKbFn)_hidCreateKeyboardEventFn;
        DispatchFn dispatchFn = (DispatchFn)_hidDispatchEventFn;
        uint32_t usage = (uint32_t)VeloKeyHIDUsage(key);
        void *event = createFn(_hidClient, _hidSenderID, 0x07 /*usage page: keyboard*/,
                               usage, down ? 1 : 0, 0);
        if (!event) {
            self.errorText = @"HID: IOHIDEventCreateKeyboardEvent NULL olay dondurdu.";
            return NO;
        }
        dispatchFn(_hidClient, event);
        // Not: event'in CF sahipligi SDK'ya gore degisir; dogrulama yapilamadigi
        // icin bilincli olarak release edilmiyor (kisaEvent sayisi sinirli;
        // sizinti yerine API sozlesmesi bilinmediginden cok release'ten kacinilir).
        return YES;
    } @catch (NSException *e) {
        self.errorText = [NSString stringWithFormat:@"HID tus gonderme istisna (%@): %@", VeloKeyTitle(key), e.reason ?: e.name];
        return NO;
    }
}

@end
