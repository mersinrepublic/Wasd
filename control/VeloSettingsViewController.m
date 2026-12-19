// VeloSettingsViewController.m

#import "VeloSettingsViewController.h"
#import "VeloOverlay.h"
#import "VeloKeyEngine.h"
#import "VeloPrefs.h"
#import "InputBackend.h"
#import "BluetoothHIDBackend.h"

static NSString * const VeloVersionString = @"1.0.0"; // control.plist ile senkron tutun

typedef NS_ENUM(NSInteger, VeloSettingsSection) {
    VeloSectionStatus = 0,
    VeloSectionGeneral,
    VeloSectionKeyStyle,
    VeloSectionKeys,
    VeloSectionProfiles,
    VeloSectionAbout,
    VeloSectionDanger,
    VeloSectionCount
};

@interface VeloSettingsViewController ()
@property (nonatomic, weak) VeloOverlayManager *manager;
@property (nonatomic, strong) UITableView *table;
@end

@implementation VeloSettingsViewController

- (instancetype)initWithManager:(VeloOverlayManager *)manager {
    self = [super initWithNibName:nil bundle:nil];
    if (self) {
        _manager = manager;
        self.title = @"VELO WASD";
    }
    return self;
}

- (void)viewDidLoad {
    [super viewDidLoad];
    self.view.backgroundColor = [UIColor colorWithRed:0.04 green:0.07 blue:0.13 alpha:1];
    self.navigationItem.rightBarButtonItem =
        [[UIBarButtonItem alloc] initWithTitle:@"Kapat" style:UIBarButtonItemStyleDone
                                         target:self action:@selector(closeTapped)];
    _table = [[UITableView alloc] initWithFrame:self.view.bounds style:UITableViewStyleGrouped];
    _table.autoresizingMask = UIViewAutoresizingFlexibleWidth | UIViewAutoresizingFlexibleHeight;
    _table.backgroundColor = self.view.backgroundColor;
    _table.delegate = self;
    _table.dataSource = self;
    [self.view addSubview:_table];
}

- (void)viewWillAppear:(BOOL)animated {
    [super viewWillAppear:animated];
    [self.table reloadData];
}

- (void)closeTapped {
    [self.manager settingsDidDismiss];
    [self dismissViewControllerAnimated:YES completion:nil];
}

#pragma mark - Yardimcilar

- (void)persistAndRefresh {
    [VeloPrefs notifyChanged];
    [self.manager refreshFromPrefs];
}

- (UIAlertController *)alertWithTitle:(NSString *)title message:(NSString *)message {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:title message:message
                                                         preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Tamam" style:UIAlertActionStyleDefault handler:nil]];
    return a;
}

- (UITableViewCell *)makeCellWithTitle:(NSString *)title style:(UITableViewCellStyle)style {
    UITableViewCell *cell = [[UITableViewCell alloc] initWithStyle:style reuseIdentifier:nil];
    cell.textLabel.text = title;
    cell.textLabel.textColor = [UIColor whiteColor];
    cell.textLabel.font = [UIFont systemFontOfSize:15];
    cell.detailTextLabel.textColor = [UIColor colorWithWhite:0.75 alpha:1];
    cell.backgroundColor = [UIColor colorWithRed:0.07 green:0.11 blue:0.19 alpha:1];
    cell.selectionStyle = UITableViewCellSelectionStyleNone;
    return cell;
}

- (UISwitch *)switchForSection:(NSInteger)section row:(NSInteger)row on:(BOOL)on {
    UISwitch *sw = [[UISwitch alloc] initWithFrame:CGRectZero];
    sw.on = on;
    sw.tag = section * 100 + row;
    [sw addTarget:self action:@selector(switchChanged:) forControlEvents:UIControlEventValueChanged];
    return sw;
}

- (UISlider *)sliderForSection:(NSInteger)section row:(NSInteger)row min:(float)min max:(float)max value:(float)value {
    UISlider *s = [[UISlider alloc] initWithFrame:CGRectMake(0, 0, 150, 30)];
    s.minimumValue = min; s.maximumValue = max; s.value = value;
    s.tag = section * 100 + row;
    [s addTarget:self action:@selector(sliderChanged:) forControlEvents:UIControlEventValueChanged];
    [s addTarget:self action:@selector(sliderEditingEnded:) forControlEvents:UIControlEventEditingDidEnd];
    return s;
}

#pragma mark - UITableViewDataSource

- (NSInteger)numberOfSectionsInTableView:(UITableView *)tableView { return VeloSectionCount; }

- (NSInteger)tableView:(UITableView *)tableView numberOfRowsInSection:(NSInteger)section {
    switch ((VeloSettingsSection)section) {
        case VeloSectionStatus: return 4;
        case VeloSectionGeneral: return 3;
        case VeloSectionKeyStyle: return 5;
        case VeloSectionKeys: return VeloKeyCount;
        case VeloSectionProfiles: return 5;
        case VeloSectionAbout: return 5;
        case VeloSectionDanger: return 2;
        default: return 0;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForHeaderInSection:(NSInteger)section {
    switch ((VeloSettingsSection)section) {
        case VeloSectionStatus: return @"Durum";
        case VeloSectionGeneral: return @"Genel";
        case VeloSectionKeyStyle: return @"Tus Gorunumu";
        case VeloSectionKeys: return @"Tuslar (aktif profil)";
        case VeloSectionProfiles: return @"Profiller";
        case VeloSectionAbout: return @"Hakkinda";
        case VeloSectionDanger: return @"Islemler";
        default: return nil;
    }
}

- (NSString *)tableView:(UITableView *)tableView titleForFooterInSection:(NSInteger)section {
    switch ((VeloSettingsSection)section) {
        case VeloSectionStatus:
            return @"'PROB GECTI' gumusu girdinin oyunda kabul edildigi anlamina gelmez. "
                   @"Roblox iOS'un GCVirtualController girdisini kabul edip etmedigi henuz "
                   @"cihazda dogrulanmadi; bkz. docs/COMPATIBILITY.md.";
        case VeloSectionKeys:
            return @"Konumlandirma: tus uzerine 0.45 sn basili tutup surukleyin ya da "
                   @"'Duzen modu'nu acip tuslari tasiyin. Konumlar profil basina kaydedilir.";
        case VeloSectionAbout:
            return @"Lisans: MIT. Kullanim sartlari ve guvenli kaldirma icin INSTALL.md'ye bakin.";
        default: return nil;
    }
}

- (UITableViewCell *)tableView:(UITableView *)tableView cellForRowAtIndexPath:(NSIndexPath *)indexPath {
    NSInteger s = indexPath.section, r = indexPath.row;

    if (s == VeloSectionStatus) {
        if (r == 0) {
            UITableViewCell *c = [self makeCellWithTitle:[self.manager.engine.activeBackend backendName]
                                                   style:UITableViewCellStyleSubtitle];
            c.textLabel.font = [UIFont systemFontOfSize:14 weight:UIFontWeightSemibold];
            c.detailTextLabel.text = [self.manager.engine statusSummary];
            c.detailTextLabel.numberOfLines = 0;
            return c;
        } else if (r == 1) {
            UITableViewCell *c = [self makeCellWithTitle:@"Aktif profil" style:UITableViewCellStyleValue1];
            c.detailTextLabel.text = self.manager.activeProfile;
            return c;
        } else if (r == 2) {
            UITableViewCell *c = [self makeCellWithTitle:@"Uygulama" style:UITableViewCellStyleValue1];
            NSString *bid = [NSBundle mainBundle].bundleIdentifier ?: @"?";
            c.detailTextLabel.text = [NSString stringWithFormat:@"%@%@", bid,
                                      self.manager.isRobloxApp ? @" (Roblox profil)" : @""];
            c.detailTextLabel.adjustsFontSizeToFitWidth = YES;
            return c;
        } else {
            UITableViewCell *c = [self makeCellWithTitle:@"Cihaz / iOS" style:UITableViewCellStyleValue1];
            UIDevice *d = [UIDevice currentDevice];
            c.detailTextLabel.text = [NSString stringWithFormat:@"%@ · iOS %@",
                                      d.model ?: @"iPhone", d.systemVersion ?: @"?"];
            return c;
        }
    }

    if (s == VeloSectionGeneral) {
        if (r == 0) {
            UITableViewCell *c = [self makeCellWithTitle:@"Sistemi etkinlestir" style:UITableViewCellStyleDefault];
            c.accessoryView = [self switchForSection:s row:r on:[VeloPrefs boolForKey:VeloPrefEnabled defaultValue:YES]];
            return c;
        } else if (r == 1) {
            UITableViewCell *c = [self makeCellWithTitle:@"Kontrol panelini goster" style:UITableViewCellStyleDefault];
            c.accessoryView = [self switchForSection:s row:r on:[VeloPrefs boolForKey:VeloPrefOverlayVisible defaultValue:YES]];
            return c;
        } else {
            UITableViewCell *c = [self makeCellWithTitle:@"Girdi backend'i" style:UITableViewCellStyleDefault];
            NSArray<NSString *> *titles = @[@"Auto", @"Gamepad", @"HID", @"Kapali"];
            NSArray<NSString *> *values = @[@"auto", @"gamecontroller", @"hid", @"none"];
            UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:titles];
            NSString *cur = [VeloPrefs stringForKey:VeloPrefBackendMode defaultValue:@"auto"] ?: @"auto";
            NSInteger idx = [values indexOfObject:cur];
            seg.selectedSegmentIndex = (idx == NSNotFound ? 0 : idx);
            seg.frame = CGRectMake(0, 0, 190, 30);
            seg.tag = s * 100 + r;
            [seg addTarget:self action:@selector(backendSegmentChanged:) forControlEvents:UIControlEventValueChanged];
            c.accessoryView = seg;
            return c;
        }
    }

    if (s == VeloSectionKeyStyle) {
        if (r == 0) {
            UITableViewCell *c = [self makeCellWithTitle:@"Tus boyutu" style:UITableViewCellStyleValue1];
            double v = [VeloPrefs doubleForKey:VeloPrefKeySize defaultValue:64];
            c.detailTextLabel.text = [NSString stringWithFormat:@"%.0f pt", v];
            c.accessoryView = [self sliderForSection:s row:r min:36 max:110 value:(float)v];
            return c;
        } else if (r == 1) {
            UITableViewCell *c = [self makeCellWithTitle:@"Seffaflik" style:UITableViewCellStyleValue1];
            double v = [VeloPrefs doubleForKey:VeloPrefOpacity defaultValue:0.55];
            c.detailTextLabel.text = [NSString stringWithFormat:@"%%%.0f", v * 100];
            c.accessoryView = [self sliderForSection:s row:r min:0.15f max:1.0f value:(float)v];
            return c;
        } else if (r == 2) {
            UITableViewCell *c = [self makeCellWithTitle:@"Tuslar arasi bosluk" style:UITableViewCellStyleValue1];
            double v = [VeloPrefs doubleForKey:VeloPrefSpacing defaultValue:12];
            c.detailTextLabel.text = [NSString stringWithFormat:@"%.0f pt", v];
            c.accessoryView = [self sliderForSection:s row:r min:0 max:32 value:(float)v];
            return c;
        } else if (r == 3) {
            UITableViewCell *c = [self makeCellWithTitle:@"Duzen modu (surukleme)" style:UITableViewCellStyleDefault];
            c.accessoryView = [self switchForSection:s row:r on:[VeloPrefs boolForKey:VeloPrefEditMode defaultValue:NO]];
            return c;
        } else {
            UITableViewCell *c = [self makeCellWithTitle:@"Varsayilan konumlara don" style:UITableViewCellStyleDefault];
            c.selectionStyle = UITableViewCellSelectionStyleBlue;
            c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            return c;
        }
    }

    if (s == VeloSectionKeys) {
        VeloKey key = (VeloKey)r;
        NSArray<NSNumber *> *enabled = [VeloPrefs enabledKeysForProfile:self.manager.activeProfile];
        UITableViewCell *c = [self makeCellWithTitle:VeloKeyTitle(key) style:UITableViewCellStyleValue1];
        c.detailTextLabel.text = [NSString stringWithFormat:@"HID 0x%02lX", (unsigned long)VeloKeyHIDUsage(key)];
        c.accessoryView = [self switchForSection:s row:r on:[enabled containsObject:@(key)]];
        return c;
    }

    if (s == VeloSectionProfiles) {
        if (r == 0) {
            UITableViewCell *c = [self makeCellWithTitle:@"Aktif profil" style:UITableViewCellStyleDefault];
            NSMutableArray<NSString *> *titles = [@[@"Genel", @"Roblox"] mutableCopy];
            NSMutableArray<NSString *> *values = [@[@"general", @"roblox"] mutableCopy];
            for (NSString *p in [VeloPrefs customProfileNames]) {
                [titles addObject:p]; [values addObject:p];
            }
            UISegmentedControl *seg = [[UISegmentedControl alloc] initWithItems:titles];
            NSInteger idx = [values indexOfObject:self.manager.activeProfile];
            seg.selectedSegmentIndex = (idx == NSNotFound ? 0 : idx);
            seg.frame = CGRectMake(0, 0, 210, 30);
            seg.tag = s * 100 + r;
            [seg addTarget:self action:@selector(profileSegmentChanged:) forControlEvents:UIControlEventValueChanged];
            c.accessoryView = seg;
            return c;
        } else if (r == 1) {
            UITableViewCell *c = [self makeCellWithTitle:@"Ozel profil olustur…" style:UITableViewCellStyleDefault];
            c.selectionStyle = UITableViewCellSelectionStyleBlue;
            return c;
        } else if (r == 2) {
            UITableViewCell *c = [self makeCellWithTitle:@"Aktif ozel profili sil" style:UITableViewCellStyleDefault];
            c.selectionStyle = UITableViewCellSelectionStyleBlue;
            c.textLabel.textColor = [UIColor colorWithRed:1 green:0.45 blue:0.4 alpha:1];
            return c;
        } else if (r == 3) {
            UITableViewCell *c = [self makeCellWithTitle:@"Disari aktar (JSON)" style:UITableViewCellStyleDefault];
            c.selectionStyle = UITableViewCellSelectionStyleBlue;
            return c;
        } else {
            UITableViewCell *c = [self makeCellWithTitle:@"Iceri aktar (JSON)…" style:UITableViewCellStyleDefault];
            c.selectionStyle = UITableViewCellSelectionStyleBlue;
            return c;
        }
    }

    if (s == VeloSectionAbout) {
        if (r == 0) {
            UITableViewCell *c = [self makeCellWithTitle:@"Surum" style:UITableViewCellStyleValue1];
            c.detailTextLabel.text = VeloVersionString;
            return c;
        } else if (r == 1) {
            UITableViewCell *c = [self makeCellWithTitle:@"Gelistirici" style:UITableViewCellStyleValue1];
            c.detailTextLabel.text = @"VELO WASD katilimcilari";
            c.detailTextLabel.adjustsFontSizeToFitWidth = YES;
            return c;
        } else if (r == 2) {
            UITableViewCell *c = [self makeCellWithTitle:@"Uyumluluk" style:UITableViewCellStyleSubtitle];
            c.detailTextLabel.text = @"iOS 14+ · rootless (arm64). iPhone 11 / iOS 27.2.1 cihazda dogrulanmadi.";
            c.detailTextLabel.numberOfLines = 0;
            return c;
        } else if (r == 3) {
            UITableViewCell *c = [self makeCellWithTitle:@"Lisans" style:UITableViewCellStyleValue1];
            c.detailTextLabel.text = @"MIT";
            return c;
        } else {
            UITableViewCell *c = [self makeCellWithTitle:@"Bluetooth HID kurulumu" style:UITableViewCellStyleDefault];
            c.selectionStyle = UITableViewCellSelectionStyleBlue;
            c.accessoryType = UITableViewCellAccessoryDisclosureIndicator;
            return c;
        }
    }

    // VeloSectionDanger
    if (r == 0) {
        UITableViewCell *c = [self makeCellWithTitle:@"Basili tum tuslari birak" style:UITableViewCellStyleDefault];
        c.selectionStyle = UITableViewCellSelectionStyleBlue;
        return c;
    } else {
        UITableViewCell *c = [self makeCellWithTitle:@"Tum ayarlari sifirla" style:UITableViewCellStyleDefault];
        c.selectionStyle = UITableViewCellSelectionStyleBlue;
        c.textLabel.textColor = [UIColor colorWithRed:1 green:0.45 blue:0.4 alpha:1];
        return c;
    }
}

#pragma mark - Secim

- (void)tableView:(UITableView *)tableView didSelectRowAtIndexPath:(NSIndexPath *)indexPath {
    [tableView deselectRowAtIndexPath:indexPath animated:YES];
    NSInteger s = indexPath.section, r = indexPath.row;

    if (s == VeloSectionKeyStyle && r == 4) {
        [self.manager resetPositionsForActiveProfile];
        [self presentViewController:[self alertWithTitle:@"Konumlar sifirlandi"
                                                   message:@"Aktif profilin tus konumlari varsayilana dondu."]
                           animated:YES completion:nil];
        return;
    }
    if (s == VeloSectionProfiles) {
        if (r == 1) { [self promptNewProfile]; return; }
        if (r == 2) { [self promptDeleteActiveProfile]; return; }
        if (r == 3) { [self exportSettings]; return; }
        if (r == 4) { [self promptImport]; return; }
    }
    if (s == VeloSectionAbout && r == 4) {
        [self presentViewController:[self alertWithTitle:@"Bluetooth HID"
                                                   message:[BluetoothHIDBackend setupInstructions]]
                           animated:YES completion:nil];
        return;
    }
    if (s == VeloSectionDanger && r == 0) {
        [self.manager.engine releaseAll];
        [self.table reloadData];
        return;
    }
    if (s == VeloSectionDanger && r == 1) {
        UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Tum ayarlar sifirlansin mi?"
                                                                   message:@"Profiller, konumlar ve tercihler silinecek."
                                                            preferredStyle:UIAlertControllerStyleAlert];
        [a addAction:[UIAlertAction actionWithTitle:@"Vazgec" style:UIAlertActionStyleCancel handler:nil]];
        [a addAction:[UIAlertAction actionWithTitle:@"Sifirla" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *_) {
            [VeloPrefs resetAllKnownKeys];
            [self.manager refreshFromPrefs];
            [self.table reloadData];
        }]];
        [self presentViewController:a animated:YES completion:nil];
        return;
    }
}

#pragma mark - Kontroller

- (void)switchChanged:(UISwitch *)sender {
    NSInteger section = sender.tag / 100, row = sender.tag % 100;
    BOOL on = sender.isOn;
    if (section == VeloSectionGeneral && row == 0) {
        [VeloPrefs setBool:on forKey:VeloPrefEnabled];
    } else if (section == VeloSectionGeneral && row == 1) {
        [VeloPrefs setBool:on forKey:VeloPrefOverlayVisible];
    } else if (section == VeloSectionKeyStyle && row == 3) {
        [VeloPrefs setBool:on forKey:VeloPrefEditMode];
        [self.manager setEditMode:on];
        return; // setEditMode kendi guncellemesini yapar
    } else if (section == VeloSectionKeys) {
        NSMutableArray<NSNumber *> *enabled = [[VeloPrefs enabledKeysForProfile:self.manager.activeProfile] mutableCopy];
        NSNumber *key = @(row);
        if (on && ![enabled containsObject:key]) [enabled addObject:key];
        if (!on) [enabled removeObject:key];
        [VeloPrefs setEnabledKeys:[enabled copy] forProfile:self.manager.activeProfile];
    }
    [self persistAndRefresh];
}

- (void)sliderChanged:(UISlider *)sender {
    NSInteger section = sender.tag / 100, row = sender.tag % 100;
    if (section != VeloSectionKeyStyle) return;
    if (row == 0) [VeloPrefs setDouble:sender.value forKey:VeloPrefKeySize];
    else if (row == 1) [VeloPrefs setDouble:sender.value forKey:VeloPrefOpacity];
    else if (row == 2) [VeloPrefs setDouble:sender.value forKey:VeloPrefSpacing];
    [self.manager refreshFromPrefs];
}

- (void)sliderEditingEnded:(UISlider *)sender {
    [VeloPrefs notifyChanged];
    [self.table reloadData];
}

- (void)backendSegmentChanged:(UISegmentedControl *)sender {
    NSArray<NSString *> *values = @[@"auto", @"gamecontroller", @"hid", @"none"];
    if (sender.selectedSegmentIndex < 0 || sender.selectedSegmentIndex >= (NSInteger)values.count) return;
    [VeloPrefs setString:values[sender.selectedSegmentIndex] forKey:VeloPrefBackendMode];
    [self.manager.engine reloadBackend];
    [self persistAndRefresh];
    [self.table reloadData];
}

- (void)profileSegmentChanged:(UISegmentedControl *)sender {
    NSMutableArray<NSString *> *values = [@[@"general", @"roblox"] mutableCopy];
    for (NSString *p in [VeloPrefs customProfileNames]) [values addObject:p];
    if (sender.selectedSegmentIndex < 0 || sender.selectedSegmentIndex >= (NSInteger)values.count) return;
    [self.manager setActiveProfile:values[sender.selectedSegmentIndex]];
    [self.table reloadData];
}

#pragma mark - Profil islemleri

- (void)promptNewProfile {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Yeni ozel profil"
                                                              message:@"Profil adi (harf, rakam, _):"
                                                       preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *tf) { tf.placeholder = @"or. MyProfile"; }];
    [a addAction:[UIAlertAction actionWithTitle:@"Vazgec" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [a addAction:[UIAlertAction actionWithTitle:@"Olustur" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        VeloSettingsViewController *strongSelf = weakSelf;
        if (!strongSelf) return;
        NSString *name = a.textFields.firstObject.text ?: @"";
        if ([VeloPrefs addCustomProfileNamed:name]) {
            [strongSelf.manager setActiveProfile:[VeloPrefs sanitizedProfileName:name]];
            [strongSelf.table reloadData];
        } else {
            [strongSelf presentViewController:[strongSelf alertWithTitle:@"Olusturulamadi"
                                                                    message:@"Bu ad gecersiz veya zaten kullaniliyor (general/roblox dahil)."]
                                     animated:YES completion:nil];
        }
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)promptDeleteActiveProfile {
    NSString *active = self.manager.activeProfile;
    if ([active isEqualToString:@"general"] || [active isEqualToString:@"roblox"]) {
        [self presentViewController:[self alertWithTitle:@"Silinemez"
                                                   message:@"Yerlesik profiller (genel/roblox) silinemez."]
                           animated:YES completion:nil];
        return;
    }
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Profil silinsin mi?"
                                                              message:active
                                                       preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Vazgec" style:UIAlertActionStyleCancel handler:nil]];
    [a addAction:[UIAlertAction actionWithTitle:@"Sil" style:UIAlertActionStyleDestructive handler:^(UIAlertAction *_) {
        [VeloPrefs removeCustomProfileNamed:active];
        [self.manager setActiveProfile:@"general"];
        [self.table reloadData];
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)exportSettings {
    NSDictionary *dict = [VeloPrefs exportableSettings];
    NSData *data = [NSJSONSerialization dataWithJSONObject:dict options:NSJSONWritingPrettyPrinted error:nil];
    NSString *json = data ? [[NSString alloc] initWithData:data encoding:NSUTF8StringEncoding] : @"{}";
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Disari aktarim (JSON)"
                                                               message:json
                                                        preferredStyle:UIAlertControllerStyleAlert];
    [a addAction:[UIAlertAction actionWithTitle:@"Panoya kopyala" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        [UIPasteboard generalPasteboard].string = json;
    }]];
    [a addAction:[UIAlertAction actionWithTitle:@"Kapat" style:UIAlertActionStyleCancel handler:nil]];
    [self presentViewController:a animated:YES completion:nil];
}

- (void)promptImport {
    UIAlertController *a = [UIAlertController alertControllerWithTitle:@"Iceri aktar (JSON)"
                                                              message:@"Panodan yapistirin veya yazin:"
                                                       preferredStyle:UIAlertControllerStyleAlert];
    [a addTextFieldWithConfigurationHandler:^(UITextField *tf) {
        tf.text = [UIPasteboard generalPasteboard].string;
        tf.placeholder = @"{\"veloKeySize\": 64, ...}";
    }];
    [a addAction:[UIAlertAction actionWithTitle:@"Vazgec" style:UIAlertActionStyleCancel handler:nil]];
    __weak typeof(self) weakSelf = self;
    [a addAction:[UIAlertAction actionWithTitle:@"Aktar" style:UIAlertActionStyleDefault handler:^(UIAlertAction *_) {
        VeloSettingsViewController *strongSelf = weakSelf;
        if (!strongSelf) return;
        NSString *text = a.textFields.firstObject.text ?: @"";
        NSData *data = [text dataUsingEncoding:NSUTF8StringEncoding];
        NSError *err = nil;
        id obj = [NSJSONSerialization JSONObjectWithData:data options:0 error:&err];
        NSString *errorText = nil;
        BOOL ok = [obj isKindOfClass:[NSDictionary class]] &&
                  [VeloPrefs importSettingsFromDictionary:obj error:&errorText];
        if (ok) {
            [strongSelf.manager refreshFromPrefs];
            [strongSelf.table reloadData];
        } else {
            [strongSelf presentViewController:
             [strongSelf alertWithTitle:@"Aktarim basarisiz"
                                message:errorText ?: (err.localizedDescription ?: @"Gecersiz JSON.")]
                                animated:YES completion:nil];
        }
    }]];
    [self presentViewController:a animated:YES completion:nil];
}

@end
