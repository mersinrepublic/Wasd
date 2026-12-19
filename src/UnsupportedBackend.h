// UnsupportedBackend.h — hicbir girdi yolu kullanilamadiginda.
// Kasitli olarak "calisiyormus gibi" davranmaz: tum gonderimler no-op'tur,
// durum Available degil Unavailable/Failed olarak raporlanir ve UI'da
// neden kullanilamadigi goruntulenir.

#import "InputBackend.h"

@interface UnsupportedBackend : NSObject <VeloInputBackend>
- (instancetype)initWithReason:(NSString *)reason;
@end
