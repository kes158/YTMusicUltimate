#import <UIKit/UIKit.h>

// YTKACE reference for the native Premium wordmark assets:
// https://github.com/itzzace/ytkace/blob/3da1f8cf061674432398f3f83334d1256db01654/Tweak/Features/Appearance/PremiumLogoHooks.mm
// Verified in YouTube Music 9.47.2: YTMResources selects
// ytm-logo-white-ringo2/ringo3 for the navigation bar. Hook its image getter
// so its existing size calculation also uses the Premium image's dimensions.
@interface YTMResources : NSObject
+ (UIImage *)ytmLogoNavigationBarImage;
@end

@interface YTUIResources : NSObject
+ (UIImage *)youtubePremiumLogoWithPageStyle:(NSInteger)pageStyle;
@end

%hook YTMResources
+ (UIImage *)ytmLogoNavigationBarImage {
    NSDictionary *prefs = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    if ([prefs[@"YTMUltimateIsEnabled"] boolValue] && [prefs[@"premiumLogo"] boolValue]) {
        Class resources = %c(YTUIResources);
        if ([resources respondsToSelector:@selector(youtubePremiumLogoWithPageStyle:)]) {
            // The stock navigation wordmark is white. Page style 1 chooses
            // the white Premium wordmark, including the app's Cairo variant.
            UIImage *premium = [resources youtubePremiumLogoWithPageStyle:1];
            if (premium) return premium;
        }
    }
    return %orig;
}
%end
