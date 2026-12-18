// VeloSettingsViewController.h — uygulama ici VELO WASD ayarlar paneli.
// PreferenceLoader panelinden (preferences/) bagimsiz, UIKit ile calisir;
// ayni CFPreferences alanini (com.velo.wasd) paylasir.

#import <UIKit/UIKit.h>

@class VeloOverlayManager;

@interface VeloSettingsViewController : UIViewController <UITableViewDelegate, UITableViewDataSource>
- (instancetype)initWithManager:(VeloOverlayManager *)manager;
@end
