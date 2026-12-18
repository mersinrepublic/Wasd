// PSListController.h — PreferenceLoader icin en dusuk yuzeyli bildirimler.
// Preferences.framework baglanmadan yalnizca UIKit ile derlenir; sinif
// adi calisma aninda Settings surecindeki gercek PSListController'a
// cozulur. Bu dosya ozel bir cerceve baglantisi gerektirmez.

#import <UIKit/UIKit.h>

@class PSSpecifier;

@interface PSSpecifier : NSObject
+ (instancetype)preferenceSpecifierNamed:(NSString *)name
                                  target:(id)target
                                     set:(SEL)setSelector
                                     get:(SEL)getSelector
                                  detail:(Class)detail
                                    cell:(int)cell
                                    edit:(Class)edit;
@end

@interface PSListController : UIViewController
- (NSArray<PSSpecifier *> *)loadSpecifiersFromPlistName:(NSString *)plistName
                                                 target:(id)target;
@end
