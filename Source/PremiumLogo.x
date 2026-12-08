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
static BOOL YTMULogoColumns(UIImage *image, CGRect *iconRect, CGRect *textRect) {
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
    YTMULogoInkBounds text;
    BOOL hasText = found && YTMUFindLogoTextBounds(pixels, width, height, rowBytes, ranges.textStart, &text);
    CGContextRelease(context);
    free(pixels);
    if (!found) return NO;
    *iconRect = CGRectMake(ranges.iconStart, 0, ranges.iconEnd - ranges.iconStart, height);
    *textRect = hasText ? CGRectMake(text.x, text.y, text.width, text.height) : CGRectZero;
    return YES;
}

static UIImage *YTMUMusicPremiumLogo(UIImage *music, UIImage *premium) {
    CGRect musicIcon, musicText, youtubeIcon, premiumText;
    if (!YTMULogoColumns(music, &musicIcon, &musicText) ||
        !YTMULogoColumns(premium, &youtubeIcon, &premiumText) ||
        CGRectIsEmpty(premiumText)) return nil;

    CGFloat height = music.size.height;
    CGRect targetText;
    if (!CGRectIsEmpty(musicText)) {
        targetText = CGRectMake(musicText.origin.x / music.scale, musicText.origin.y / music.scale,
                               musicText.size.width / music.scale, musicText.size.height / music.scale);
    } else {
        // Some versions show only the circle. Still measure the stock Music
        // wordmark rather than deriving the font height from the Premium canvas.
        UIImage *reference = [UIImage imageNamed:@"ytm-logo-white-ringo2" inBundle:NSBundle.mainBundle
                        compatibleWithTraitCollection:nil];
        CGRect referenceIcon, referenceText;
        if (!YTMULogoColumns(reference, &referenceIcon, &referenceText) || CGRectIsEmpty(referenceText)) return nil;
        CGFloat factor = height / CGImageGetHeight(reference.CGImage);
        targetText = CGRectMake(CGRectGetMaxX(musicIcon) / music.scale +
                                (referenceText.origin.x - CGRectGetMaxX(referenceIcon)) * factor,
                                referenceText.origin.y * factor,
                                referenceText.size.width * factor, referenceText.size.height * factor);
    }
    // Preserve the actual Music glyph height and vertical placement, not the
    // total asset height: Premium assets can have much larger transparent margins.
    CGFloat ratio = targetText.size.height / premiumText.size.height;
    CGFloat textWidth = premiumText.size.width * ratio;
    CGFloat rightMargin = !CGRectIsEmpty(musicText)
        ? music.size.width - CGRectGetMaxX(musicText) / music.scale : 0;
    CGRect iconRect = CGRectMake(0, 0, CGRectGetMaxX(musicIcon), CGImageGetHeight(music.CGImage));
    CGImageRef icon = CGImageCreateWithImageInRect(music.CGImage, iconRect);
    CGImageRef text = CGImageCreateWithImageInRect(premium.CGImage, premiumText);
    if (!icon || !text) {
        if (icon) CGImageRelease(icon);
        if (text) CGImageRelease(text);
        return nil;
    }
    CGFloat iconWidth = iconRect.size.width / music.scale;
    UIGraphicsImageRendererFormat *format = [UIGraphicsImageRendererFormat defaultFormat];
    format.scale = MAX(music.scale, premium.scale);
    format.opaque = NO;
    UIGraphicsImageRenderer *renderer = [[UIGraphicsImageRenderer alloc]
        initWithSize:CGSizeMake(targetText.origin.x + textWidth + rightMargin, height) format:format];
    UIImage *result = [renderer imageWithActions:^(UIGraphicsImageRendererContext *context) {
        [[UIImage imageWithCGImage:icon] drawInRect:CGRectMake(0, 0, iconWidth, height)];
        [[UIImage imageWithCGImage:text] drawInRect:CGRectMake(targetText.origin.x, targetText.origin.y, textWidth, targetText.size.height)];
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
