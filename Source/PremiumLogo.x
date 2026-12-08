#import <UIKit/UIKit.h>
#import <stdlib.h>
#import "Utils/YTMULogoColumns.h"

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

// Find the first visible component (the service icon) and the start of the
// wordmark after its transparent gap. Inspect alpha rather than assuming an
// icon width: the standard and Cairo assets have different proportions.
static BOOL YTMULogoColumns(UIImage *image, CGRect *iconRect, CGFloat *textStart) {
    CGImageRef cgImage = image.CGImage;
    if (!cgImage) return NO;
    size_t width = CGImageGetWidth(cgImage), height = CGImageGetHeight(cgImage);
    if (!width || !height || width > 4096 || height > 4096) return NO;
    size_t rowBytes = width * 4;
    unsigned char *pixels = calloc(height, rowBytes);
    if (!pixels) return NO;
    CGColorSpaceRef space = CGColorSpaceCreateDeviceRGB();
    CGContextRef context = CGBitmapContextCreate(pixels, width, height, 8, rowBytes, space,
        kCGImageAlphaPremultipliedLast | kCGBitmapByteOrder32Big);
    CGColorSpaceRelease(space);
    if (!context) { free(pixels); return NO; }
    CGContextDrawImage(context, CGRectMake(0, 0, width, height), cgImage);
    YTMULogoColumnRanges ranges;
    BOOL found = YTMUFindLogoColumns(pixels, width, height, rowBytes, &ranges);
    CGContextRelease(context);
    free(pixels);
    if (!found) return NO;
    *iconRect = CGRectMake(ranges.iconStart, 0, ranges.iconEnd - ranges.iconStart, height);
    *textStart = ranges.textStart;
    return YES;
}

static UIImage *YTMUMusicPremiumLogo(UIImage *music, UIImage *premium) {
    CGRect musicIcon, youtubeIcon;
    CGFloat musicText, premiumText;
    if (!YTMULogoColumns(music, &musicIcon, &musicText) ||
        !YTMULogoColumns(premium, &youtubeIcon, &premiumText) ||
        premiumText >= CGImageGetWidth(premium.CGImage)) return nil;

    CGImageRef icon = CGImageCreateWithImageInRect(music.CGImage, musicIcon);
    CGRect textRect = CGRectMake(premiumText, 0,
        CGImageGetWidth(premium.CGImage) - premiumText, CGImageGetHeight(premium.CGImage));
    CGImageRef text = CGImageCreateWithImageInRect(premium.CGImage, textRect);
    if (!icon || !text) {
        if (icon) CGImageRelease(icon);
        if (text) CGImageRelease(text);
        return nil;
    }
    CGFloat height = music.size.height;
    CGFloat iconWidth = musicIcon.size.width / music.scale;
    CGFloat ratio = height / textRect.size.height;
    CGFloat gap = (premiumText - CGRectGetMaxX(youtubeIcon)) * ratio;
    CGFloat textWidth = textRect.size.width * ratio;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = MAX(music.scale, premium.scale);
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc]
        initWithSize:CGSizeMake(iconWidth + gap + textWidth, height) format:format];
    UIImage *result = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[UIImage imageWithCGImage:icon] drawInRect:CGRectMake(0, 0, iconWidth, height)];
        [[UIImage imageWithCGImage:text] drawInRect:CGRectMake(iconWidth + gap, 0, textWidth, height)];
    }];
    CGImageRelease(icon);
    CGImageRelease(text);
    return [result imageWithRenderingMode:UIImageRenderingModeAlwaysOriginal];
}

%hook YTMResources
+ (UIImage *)ytmLogoNavigationBarImage {
    UIImage *original = %orig;
    NSDictionary *prefs = [[NSUserDefaults standardUserDefaults] dictionaryForKey:@"YTMUltimate"];
    if ([prefs[@"YTMUltimateIsEnabled"] boolValue] && [prefs[@"premiumLogo"] boolValue]) {
        Class resources = %c(YTUIResources);
        if ([resources respondsToSelector:@selector(youtubePremiumLogoWithPageStyle:)]) {
            // The stock navigation wordmark is white. Page style 1 chooses
            // the white Premium wordmark, including the app's Cairo variant.
            UIImage *premium = [resources youtubePremiumLogoWithPageStyle:1];
            if (premium && original) {
                // Keep both sources alive with the cache so pointer comparison
                // cannot accidentally match recycled image objects.
                static UIImage *lastMusic, *lastPremium, *composed;
                @synchronized(resources) {
                    if (lastMusic != original || lastPremium != premium) {
                        composed = YTMUMusicPremiumLogo(original, premium);
                        lastMusic = original;
                        lastPremium = premium;
                    }
                    if (composed) return composed;
                }
            }
        }
    }
    return original;
}
%end
