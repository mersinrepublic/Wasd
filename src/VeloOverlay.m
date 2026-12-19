// VeloOverlay.m
// Pencere: on plandaki UIWindowScene'e bagli, keyWindow OLMAYAN overlay
// penceresi (oyunun keyWindow'unu calmaz). Tuslar disa tasma yapmaz:
// kok gorunum hitTest'te kendini gecirmez, yalnizca tuslar ve VELO
// tutamaci dokunma alir. Coklu dokunma: her tus ayri UIView oldugundan
// UIKit ayni anda birden cok parmak olayini ilgili tuslara dagitir.

#import "VeloOverlay.h"
#import "VeloKeyEngine.h"
#import "VeloPrefs.h"
#import "VeloSettingsViewController.h"
#import <UIKit/UIKit.h>
#import <QuartzCore/QuartzCore.h>

static NSString * const VeloHandleKey = @"__handle";

#pragma mark - Darwin bildirimi

static void VeloPrefsChangedCallback(CFNotificationCenterRef center, void *observer,
                                     CFStringRef name, const void *object,
                                     CFDictionaryRef userInfo) {
    VeloOverlayManager *manager = (__bridge VeloOverlayManager *)observer;
    dispatch_async(dispatch_get_main_queue(), ^{
        [manager refreshFromPrefs];
    });
}

#pragma mark - Kok gorunum (dokunmalari gecirir)

@interface VeloRootView : UIView
@end

@implementation VeloRootView
- (UIView *)hitTest:(CGPoint)point withEvent:(UIEvent *)event {
    UIView *hit = [super hitTest:point withEvent:event];
    return (hit == self) ? nil : hit; // tus disina dokunma oyuna gecer
}
@end

#pragma mark - Tus gorunumu

@interface VeloKeyView : UIView <UIGestureRecognizerDelegate>
@property (nonatomic, readonly) VeloKey key;
@property (nonatomic, weak) VeloOverlayManager *manager;
@property (nonatomic) BOOL pressedVisual;
@property (nonatomic) BOOL editMode;
@property (nonatomic) CGFloat opacityValue;
- (instancetype)initWithKey:(VeloKey)key title:(NSString *)title manager:(VeloOverlayManager *)manager;
- (void)updateBackground;
@end

@implementation VeloKeyView {
    UILabel *_title;
    CGPoint _dragOffset;
    BOOL _dragging;
    BOOL _longPressActive;
    UILongPressGestureRecognizer *_longPress;
}

- (instancetype)initWithKey:(VeloKey)key title:(NSString *)title manager:(VeloOverlayManager *)manager {
    self = [super initWithFrame:CGRectMake(0, 0, 64, 64)];
    if (self) {
        _key = key;
        _manager = manager;
        self.multipleTouchEnabled = YES;
        self.userInteractionEnabled = YES;
        self.layer.cornerRadius = 14;
        self.layer.borderWidth = 1.5;
        self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.55].CGColor;
        self.layer.shadowColor = [UIColor blackColor].CGColor;
        self.layer.shadowOpacity = 0.35;
        self.layer.shadowRadius = 6;
        self.layer.shadowOffset = CGSizeMake(0, 2);

        _title = [[UILabel alloc] initWithFrame:self.bounds];
        _title.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        _title.text = title;
        _title.textColor = [UIColor whiteColor];
        _title.font = [UIFont systemFontOfSize:17 weight:UIFontWeightSemibold];
        _title.textAlignment = NSTextAlignmentCenter;
        _title.userInteractionEnabled = NO;
        [self addSubview:_title];

        _longPress = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        _longPress.minimumPressDuration = 0.45;
        _longPress.cancelsTouchesInView = YES;
        _longPress.delegate = self;
        [self addGestureRecognizer:_longPress];
        [self updateBackground];
    }
    return self;
}

- (void)setOpacityValue:(CGFloat)opacityValue {
    _opacityValue = opacityValue;
    [self updateBackground];
}

- (void)setEditMode:(BOOL)editMode {
    _editMode = editMode;
    self.layer.borderWidth = editMode ? 3.0 : 1.5;
    self.layer.borderColor = (editMode
        ? [UIColor colorWithRed:1.0 green:0.78 blue:0.18 alpha:0.95]
        : [[UIColor whiteColor] colorWithAlphaComponent:0.55]).CGColor;
    [self updateBackground];
}

- (void)updateBackground {
    UIColor *base = self.pressedVisual
        ? [UIColor colorWithRed:0.10 green:0.35 blue:0.90 alpha:self.opacityValue]
        : [UIColor colorWithRed:0.03 green:0.07 blue:0.16 alpha:self.opacityValue];
    self.backgroundColor = base;
    _title.font = [UIFont systemFontOfSize:MAX(12, self.bounds.size.width * 0.26) weight:UIFontWeightSemibold];
}

- (void)setPressedVisual:(BOOL)pressed {
    _pressedVisual = pressed;
    [UIView animateWithDuration:0.12 delay:0 options:UIViewAnimationOptionAllowUserInteraction | UIViewAnimationOptionBeginFromCurrentState
                     animations:^{
                         self.transform = pressed ? CGAffineTransformMakeScale(0.92, 0.92) : CGAffineTransformIdentity;
                     } completion:nil];
    [self updateBackground];
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)g {
    if (self.editMode) return;
    if (g.state == UIGestureRecognizerStateBegan) {
        _longPressActive = YES;
        _dragging = YES;
        // Basili tus birakilir; artik surukleme modundasiniz.
        [self.manager.engine keyUp:self.key];
        [self setPressedVisual:NO];
        CGPoint loc = [g locationInView:self.superview];
        _dragOffset = CGPointMake(loc.x - self.center.x, loc.y - self.center.y);
    } else if (g.state == UIGestureRecognizerStateChanged && _dragging) {
        CGPoint loc = [g locationInView:self.superview];
        self.center = [self clampedCenter:CGPointMake(loc.x - _dragOffset.x, loc.y - _dragOffset.y)];
        [self.manager keyDidMove:self.key toCenter:self.center];
    } else if (g.state == UIGestureRecognizerStateEnded ||
               g.state == UIGestureRecognizerStateCancelled ||
               g.state == UIGestureRecognizerStateFailed) {
        if (_dragging) {
            _dragging = NO;
            [self.manager keyDidMove:self.key toCenter:self.center];
            [self.manager savePositions];
        }
        _longPressActive = NO;
    }
}

- (CGPoint)clampedCenter:(CGPoint)center {
    CGRect b = self.superview.bounds;
    CGFloat halfW = self.bounds.size.width / 2.0;
    CGFloat halfH = self.bounds.size.height / 2.0;
    center.x = MIN(MAX(center.x, halfW), MAX(halfW, b.size.width - halfW));
    center.y = MIN(MAX(center.y, halfH), MAX(halfH, b.size.height - halfH));
    return center;
}

// --- Dokunma olaylari (basma / tutma / kaldirma / iptal) ---

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesBegan:touches withEvent:event];
    if (self.editMode) {
        UITouch *t = touches.anyObject;
        CGPoint loc = [t locationInView:self.superview];
        _dragOffset = CGPointMake(loc.x - self.center.x, loc.y - self.center.y);
        _dragging = YES;
        return;
    }
    if (![self.manager.engine isKeyPressed:self.key]) {
        [self.manager.engine keyDown:self.key];
        [self setPressedVisual:YES];
    }
}

- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesMoved:touches withEvent:event];
    // Normal modda parmak kaydirilirsa tus BASILI kalir (surukleme
    // yalnizca long-press veya edit modunda devreye girer); boylece
    // oyun sirasinda kazara konum bozulmasi yasanmaz.
    if (self.editMode && _dragging) {
        UITouch *t = touches.anyObject;
        CGPoint loc = [t locationInView:self.superview];
        self.center = [self clampedCenter:CGPointMake(loc.x - _dragOffset.x, loc.y - _dragOffset.y)];
        [self.manager keyDidMove:self.key toCenter:self.center];
    }
}

- (void)finishTouch:(BOOL)cancelled {
    if (_longPressActive) {
        // Gesture yonetiyor; iptal burada bitirilmez.
        [self.manager.engine keyUp:self.key];
        [self setPressedVisual:NO];
        return;
    }
    if (_dragging) {
        _dragging = NO;
        [self.manager keyDidMove:self.key toCenter:self.center];
        [self.manager savePositions];
        return;
    }
    [self.manager.engine keyUp:self.key];
    [self setPressedVisual:NO];
}

- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesEnded:touches withEvent:event];
    [self finishTouch:NO];
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    [super touchesCancelled:touches withEvent:event];
    [self finishTouch:YES];
}

@end

#pragma mark - VELO tutamaci

@interface VeloHandleView : UIView
@property (nonatomic, weak) VeloOverlayManager *manager;
@end

@implementation VeloHandleView {
    CGPoint _offset;
    BOOL _dragging;
    CGPoint _start;
    NSDate *_startDate;
}

- (instancetype)initWithManager:(VeloOverlayManager *)manager {
    self = [super initWithFrame:CGRectMake(0, 0, 52, 30)];
    if (self) {
        _manager = manager;
        self.multipleTouchEnabled = YES;
        self.layer.cornerRadius = 15;
        self.layer.borderWidth = 1;
        self.layer.borderColor = [[UIColor whiteColor] colorWithAlphaComponent:0.4].CGColor;
        self.backgroundColor = [UIColor colorWithRed:0.03 green:0.07 blue:0.16 alpha:0.65];
        UILabel *l = [[UILabel alloc] initWithFrame:self.bounds];
        l.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
        l.text = @"VELO";
        l.font = [UIFont systemFontOfSize:12 weight:UIFontWeightBold];
        l.textColor = [UIColor whiteColor];
        l.textAlignment = NSTextAlignmentCenter;
        l.userInteractionEnabled = NO;
        [self addSubview:l];
        UILongPressGestureRecognizer *lp = [[UILongPressGestureRecognizer alloc] initWithTarget:self action:@selector(handleLongPress:)];
        lp.minimumPressDuration = 0.5;
        lp.cancelsTouchesInView = YES;
        [self addGestureRecognizer:lp];
    }
    return self;
}

- (void)handleLongPress:(UILongPressGestureRecognizer *)g {
    if (g.state == UIGestureRecognizerStateBegan) {
        BOOL next = !self.manager.editMode;
        [self.manager setEditMode:next];
        NSLog(@"[VELO WASD] Duzen modu %@: tuslari surukleyebilirsiniz.", next ? @"ACIK" : @"KAPALI");
    }
}

- (void)touchesBegan:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    _start = [touches.anyObject locationInView:self.superview];
    _offset = CGPointMake(_start.x - self.center.x, _start.y - self.center.y);
    _startDate = [NSDate date];
    _dragging = NO;
}
- (void)touchesMoved:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    CGPoint loc = [touches.anyObject locationInView:self.superview];
    if (self.manager.editMode) {
        _dragging = YES;
        self.center = CGPointMake(loc.x - _offset.x, loc.y - _offset.y);
        [self.manager handleDidMoveToCenter:self.center];
    }
}
- (void)touchesEnded:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event {
    BOOL isTap = !_dragging && fabs([_startDate timeIntervalSinceNow]) < 0.4;
    if (_dragging) [self.manager savePositions];
    _dragging = NO;
    if (isTap && !self.manager.editMode) {
        [self.manager showSettings];
    }
}
- (void)touchesCancelled:(NSSet<UITouch *> *)touches withEvent:(UIEvent *)event { _dragging = NO; }

@end

#pragma mark - Kok VC

@interface VeloRootViewController : UIViewController
@property (nonatomic, weak) VeloOverlayManager *manager;
@end

@implementation VeloRootViewController
- (void)loadView { self.view = [[VeloRootView alloc] initWithFrame:[UIScreen mainScreen].bounds]; }
- (void)viewDidLayoutSubviews {
    [super viewDidLayoutSubviews];
    [self.manager rootViewBoundsChanged:self.view.bounds.size];
}
@end

#pragma mark - Manager

@interface VeloOverlayManager ()
@property (nonatomic, strong) UIWindow *window;
@property (nonatomic, strong) VeloRootViewController *rootVC;
@property (nonatomic, strong) NSMutableDictionary<NSNumber *, VeloKeyView *> *keyViews;
@property (nonatomic, strong) VeloHandleView *handleView;
@property (nonatomic, strong) NSMutableDictionary<NSString *, NSDictionary *> *normalizedCenters; // title->@{x,y}
@property (nonatomic, copy) NSString *lastBackendMode;
@property (nonatomic) CGSize lastBounds;
@property (nonatomic, readwrite) VeloKeyEngine *engine;
@property (nonatomic, copy, readwrite) NSString *activeProfile;
@property (nonatomic, readwrite) BOOL editMode;
@property (nonatomic, readwrite) BOOL isRobloxAppFlag;
@end

@implementation VeloOverlayManager

+ (instancetype)sharedManager {
    static VeloOverlayManager *instance;
    static dispatch_once_t once;
    dispatch_once(&once, ^{ instance = [[self alloc] init]; });
    return instance;
}

- (instancetype)init {
    self = [super init];
    if (self) {
        _engine = [[VeloKeyEngine alloc] init];
        _keyViews = [NSMutableDictionary dictionary];
        _normalizedCenters = [NSMutableDictionary dictionary];
        _isRobloxAppFlag = [self detectRobloxApp];
        NSString *stored = [VeloPrefs stringForKey:VeloPrefActiveProfile defaultValue:@"general"];
        _activeProfile = _isRobloxAppFlag ? @"roblox" : ([self sanitizedKnownProfile:stored] ?: @"general");
        _editMode = [VeloPrefs boolForKey:VeloPrefEditMode defaultValue:NO];
        _lastBackendMode = [VeloPrefs stringForKey:VeloPrefBackendMode defaultValue:@"auto"];

        NSNotificationCenter *nc = [NSNotificationCenter defaultCenter];
        [nc addObserver:self selector:@selector(appDidBecomeActive:)
                   name:UIApplicationDidBecomeActiveNotification object:nil];
        [nc addObserver:self selector:@selector(appDidBecomeActive:)
                   name:UISceneDidActivateNotification object:nil];
        CFNotificationCenterAddObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                        (__bridge void *)self,
                                        VeloPrefsChangedCallback,
                                        (__bridge CFStringRef)VeloPrefsChangedNotification,
                                        NULL, CFNotificationSuspensionBehaviorDeliverImmediately);
    }
    return self;
}

- (void)dealloc {
    [[NSNotificationCenter defaultCenter] removeObserver:self];
    CFNotificationCenterRemoveEveryObserver(CFNotificationCenterGetDarwinNotifyCenter(),
                                            (__bridge void *)self);
}

- (NSString *)sanitizedKnownProfile:(NSString *)name {
    if (!name.length) return nil;
    NSString *clean = [VeloPrefs sanitizedProfileName:name];
    if ([clean isEqualToString:@"general"] || [clean isEqualToString:@"roblox"]) return clean;
    if ([[VeloPrefs customProfileNames] containsObject:clean]) return clean;
    return nil;
}

- (BOOL)detectRobloxApp {
    NSBundle *b = [NSBundle mainBundle];
    NSString *bid = [b.bundleIdentifier lowercaseString] ?: @"";
    if ([bid containsString:@"roblox"]) return YES;
    if ([[b.executableURL lastPathComponent] isEqualToString:@"Roblox"]) return YES;
    NSString *display = b.infoDictionary[@"CFBundleDisplayName"] ?: b.infoDictionary[@"CFBundleName"];
    if ([display caseInsensitiveCompare:@"Roblox"] == NSOrderedSame) return YES;
    return NO;
}

- (BOOL)isRobloxApp { return self.isRobloxAppFlag; }

- (void)appDidBecomeActive:(NSNotification *)note {
    [self installIfNeeded];
    [self refreshFromPrefs];
}

#pragma mark - Kurulum

- (UIWindowScene *)foregroundWindowScene {
    if (@available(iOS 13.0, *)) {
        UIWindowScene *fallback = nil;
        for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
            if (![scene isKindOfClass:[UIWindowScene class]]) continue;
            UIWindowScene *ws = (UIWindowScene *)scene;
            if (ws.activationState == UISceneActivationStateForegroundActive) return ws;
            if (!fallback && ws.activationState == UISceneActivationStateForegroundInactive) fallback = ws;
        }
        return fallback;
    }
    return nil;
}

- (void)installIfNeeded {
    if (self.window) return;
    dispatch_block_t attempt = ^{
        if (self.window) return;
        UIWindowScene *scene = [self foregroundWindowScene];
        if (!scene) {
            NSLog(@"[VELO WASD] UIWindowScene henuz bulunamadi; kurulum ertelendi.");
            return;
        }
        UIWindow *window = [[UIWindow alloc] initWithWindowScene:scene];
        window.frame = scene.screen.bounds;
        window.windowLevel = UIWindowLevelAlert; // oyunun penceresi uzerinde, keyWindow yapilmaz
        window.backgroundColor = [UIColor clearColor];
        window.opaque = NO;

        VeloRootViewController *root = [[VeloRootViewController alloc] init];
        root.manager = self;
        window.rootViewController = root;
        self.rootVC = root;
        self.window = window;

        UIView *rootView = root.view;
        // Tuslar
        for (NSInteger i = 0; i < VeloKeyCount; i++) {
            VeloKeyView *kv = [[VeloKeyView alloc] initWithKey:(VeloKey)i
                                                         title:VeloKeyTitle((VeloKey)i)
                                                       manager:self];
            [rootView addSubview:kv];
            self.keyViews[@(i)] = kv;
        }
        // VELO tutamaci
        self.handleView = [[VeloHandleView alloc] initWithManager:self];
        [rootView addSubview:self.handleView];

        [self loadProfile:self.activeProfile];
        [self applyVisualSettings];
        [self applyLayout];
        [self updateVisibility];
        window.hidden = NO; // makeKeyWindow bilincli cagrilmaz
        NSLog(@"[VELO WASD] Overlay kuruldu (profil=%@, Roblox=%d). Backend: %@",
              self.activeProfile, self.isRobloxAppFlag, [self.engine statusSummary]);
    };
    if ([NSThread isMainThread]) attempt();
    else dispatch_async(dispatch_get_main_queue(), attempt);
}

- (BOOL)isInstalled { return self.window != nil; }

- (void)updateVisibility {
    BOOL enabled = [VeloPrefs boolForKey:VeloPrefEnabled defaultValue:YES];
    BOOL visible = [VeloPrefs boolForKey:VeloPrefOverlayVisible defaultValue:YES];
    BOOL show = enabled && visible;
    if (self.window) self.window.hidden = !show;
    if (!show) [self.engine releaseAll];
}

#pragma mark - Profil / konumlar

- (void)savePositions {
    if (!self.window) return;
    UIView *rootView = self.rootVC.view;
    if (rootView.bounds.size.width <= 0) return;
    [self.normalizedCenters setObject:@{
        @"x": @(self.handleView.center.x / rootView.bounds.size.width),
        @"y": @(self.handleView.center.y / rootView.bounds.size.height)
    } forKey:VeloHandleKey];
    [VeloPrefs setPositions:[self.normalizedCenters copy] forProfile:self.activeProfile];
}

- (void)keyDidMove:(NSInteger)key toCenter:(CGPoint)center {
    UIView *rootView = self.rootVC.view;
    if (rootView.bounds.size.width <= 0) return;
    self.normalizedCenters[VeloKeyTitle((VeloKey)key)] = @{
        @"x": @(center.x / rootView.bounds.size.width),
        @"y": @(center.y / rootView.bounds.size.height)
    };
}

- (void)handleDidMoveToCenter:(CGPoint)center {
    UIView *rootView = self.rootVC.view;
    if (rootView.bounds.size.width <= 0) return;
    self.normalizedCenters[VeloHandleKey] = @{
        @"x": @(center.x / rootView.bounds.size.width),
        @"y": @(center.y / rootView.bounds.size.height)
    };
}

- (void)loadProfile:(NSString *)profile {
    [self.engine releaseAll];
    _activeProfile = [[VeloPrefs sanitizedProfileName:profile] copy];
    NSDictionary *stored = [VeloPrefs positionsForProfile:self.activeProfile];
    NSMutableDictionary *clean = [NSMutableDictionary dictionary];
    for (NSString *title in stored) {
        NSDictionary *d = stored[title];
        if ([d[@"x"] isKindOfClass:[NSNumber class]] && [d[@"y"] isKindOfClass:[NSNumber class]]) {
            clean[title] = @{@"x": @([d[@"x"] doubleValue]), @"y": @([d[@"y"] doubleValue])};
        }
    }
    self.normalizedCenters = clean;

    NSArray<NSNumber *> *enabled = [VeloPrefs enabledKeysForProfile:self.activeProfile];
    for (NSNumber *n in self.keyViews) {
        VeloKeyView *kv = self.keyViews[n];
        kv.hidden = ![enabled containsObject:n];
        kv.userInteractionEnabled = !kv.hidden;
    }
    [self applyLayout];
}

- (void)setActiveProfile:(NSString *)profile {
    NSString *clean = [VeloPrefs sanitizedProfileName:profile];
    if ([clean isEqualToString:self.activeProfile]) { [self loadProfile:clean]; return; }
    [self savePositions];
    [self loadProfile:clean];
    [VeloPrefs setString:self.activeProfile forKey:VeloPrefActiveProfile];
    [VeloPrefs notifyChanged];
}

- (void)resetPositionsForActiveProfile {
    [self.normalizedCenters removeAllObjects];
    [VeloPrefs setPositions:@{} forProfile:self.activeProfile];
    [self applyLayout];
}

- (void)setEditMode:(BOOL)editMode {
    _editMode = editMode;
    if (!editMode) [self savePositions];
    [self applyVisualSettings];
}

#pragma mark - Yerlesim

- (CGPoint)defaultCenterForKey:(VeloKey)key bounds:(CGSize)bounds keySize:(CGFloat)size spacing:(CGFloat)gap {
    CGFloat margin = 16;
    CGFloat stop = size + gap;
    CGFloat W = bounds.width, H = bounds.height;
    switch (key) {
        // Sol kumeler: WASD elmas duzeni (A solda, W ustte, S altta, D sagda)
        case VeloKeyA: return CGPointMake(margin + size / 2, H - margin - size / 2);
        case VeloKeyW: return CGPointMake(margin + stop + size / 2, H - margin - stop - size / 2);
        case VeloKeyS: return CGPointMake(margin + stop + size / 2, H - margin - size / 2);
        case VeloKeyD: return CGPointMake(margin + 2 * stop + size / 2, H - margin - size / 2);
        // Sag kumeler: F/E ust sira, SHIFT/SPACE alt sira (ayna duzen)
        case VeloKeyShift: return CGPointMake(W - margin - 2 * stop - size / 2, H - margin - size / 2);
        case VeloKeyE:     return CGPointMake(W - margin - 2 * stop - size / 2, H - margin - stop - size / 2);
        case VeloKeySpace: return CGPointMake(W - margin - stop - size / 2, H - margin - size / 2);
        case VeloKeyF:     return CGPointMake(W - margin - stop - size / 2, H - margin - stop - size / 2);
        default: return CGPointMake(W / 2, H / 2);
    }
}

- (void)applyLayout {
    if (!self.window) return;
    UIView *rootView = self.rootVC.view;
    CGSize bounds = rootView.bounds.size;
    if (bounds.width <= 0 || bounds.height <= 0) return;
    CGFloat size = [self clampedKeySize];
    CGFloat gap = [self clampedSpacing];
    for (NSNumber *n in self.keyViews) {
        VeloKeyView *kv = self.keyViews[n];
        kv.bounds = CGRectMake(0, 0, size, size);
        kv.layer.cornerRadius = size * 0.22;
        NSDictionary *norm = self.normalizedCenters[VeloKeyTitle(kv.key)];
        if (norm) {
            kv.center = CGPointMake([norm[@"x"] doubleValue] * bounds.width,
                                     [norm[@"y"] doubleValue] * bounds.height);
        } else {
            kv.center = [self defaultCenterForKey:kv.key bounds:bounds keySize:size spacing:gap];
        }
    }
    // Tutamac
    NSDictionary *hn = self.normalizedCenters[VeloHandleKey];
    if (hn) {
        self.handleView.center = CGPointMake([hn[@"x"] doubleValue] * bounds.width,
                                              [hn[@"y"] doubleValue] * bounds.height);
    } else {
        UIEdgeInsets safe = rootView.safeAreaInsets;
        self.handleView.center = CGPointMake(16 + self.handleView.bounds.size.width / 2,
                                             safe.top + 10 + self.handleView.bounds.size.height / 2);
    }
}

- (void)rootViewBoundsChanged:(CGSize)newSize {
    if (newSize.width <= 0 || newSize.height <= 0) return;
    if (CGSizeEqualToSize(newSize, self.lastBounds)) return;
    self.lastBounds = newSize;
    [self applyLayout]; // normalize merkezler yeni boyuta tasinir
}

- (CGFloat)clampedKeySize {
    double v = [VeloPrefs doubleForKey:VeloPrefKeySize defaultValue:64];
    return (CGFloat)MIN(MAX(v, 36), 110);
}
- (CGFloat)clampedSpacing {
    double v = [VeloPrefs doubleForKey:VeloPrefSpacing defaultValue:12];
    return (CGFloat)MIN(MAX(v, 0), 32);
}

- (void)applyVisualSettings {
    CGFloat opacity = (CGFloat)MIN(MAX([VeloPrefs doubleForKey:VeloPrefOpacity defaultValue:0.55], 0.15), 1.0);
    for (NSNumber *n in self.keyViews) {
        VeloKeyView *kv = self.keyViews[n];
        kv.opacityValue = opacity;
        kv.editMode = self.editMode;
        [kv updateBackground];
    }
    self.handleView.alpha = self.editMode ? 1.0 : 0.75;
}

#pragma mark - Yenileme / ayarlar

- (void)refreshFromPrefs {
    if (!self.window) { [self installIfNeeded]; return; }
    // Backend modu degistiyse yeniden sec.
    NSString *mode = [VeloPrefs stringForKey:VeloPrefBackendMode defaultValue:@"auto"] ?: @"auto";
    if (![mode isEqualToString:self.lastBackendMode]) {
        self.lastBackendMode = mode;
        [self.engine reloadBackend];
    }
    // Etkin tuslari profil verisiyle senkronla.
    BOOL edit = [VeloPrefs boolForKey:VeloPrefEditMode defaultValue:NO];
    if (edit != self.editMode) self.editMode = edit;
    [self loadProfile:self.activeProfile];
    [self applyVisualSettings];
    [self applyLayout];
    [self updateVisibility];
}

- (void)showSettings {
    if (!self.window) return;
    if (self.rootVC.presentedViewController) return;
    VeloSettingsViewController *settings = [[VeloSettingsViewController alloc] initWithManager:self];
    UINavigationController *nav = [[UINavigationController alloc] initWithRootViewController:settings];
    nav.modalPresentationStyle = UIModalPresentationFormSheet;
    [self.window makeKeyWindow]; // metin alanlari icin gerekli; kapatinca geri verilir
    [self.rootVC presentViewController:nav animated:YES completion:nil];
}

- (void)settingsDidDismiss {
    // KeyWindow'u oyunun penceresine geri ver.
    if (@available(iOS 13.0, *)) {
        for (UIWindow *w in self.window.windowScene.windows) {
            if (w != self.window && !w.isHidden) { [w makeKeyWindow]; break; }
        }
    }
    [self refreshFromPrefs];
}

@end
