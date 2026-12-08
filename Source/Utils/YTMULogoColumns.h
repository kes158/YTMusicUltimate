#ifndef YTMU_LOGO_COLUMNS_H
#define YTMU_LOGO_COLUMNS_H
#include <stddef.h>
#include <stdint.h>
#include <stdbool.h>

typedef struct {
    size_t iconStart, iconEnd, textStart;
} YTMULogoColumnRanges;

// RGBA pixels with an alpha channel in byte 3. textStart == width means
// there is only an icon; an empty/invalid image returns false.
static inline bool YTMUFindLogoColumns(const uint8_t *pixels, size_t width,
                                      size_t height, size_t stride,
                                      YTMULogoColumnRanges *ranges) {
    if (!pixels || !ranges || !width || !height || width > SIZE_MAX / 4 || stride < width * 4) return false;
    size_t first = width, end = width, text = width;
    for (size_t x = 0; x < width; x++) {
        bool visible = false;
        for (size_t y = 0; y < height; y++) {
            if (pixels[y * stride + x * 4 + 3] > 8) { visible = true; break; }
        }
        if (first == width && visible) first = x;
        else if (first != width && end == width && !visible) end = x;
        else if (end != width && visible) { text = x; break; }
    }
    if (first == width) return false;
    *ranges = (YTMULogoColumnRanges){first, end, text};
    return true;
}

typedef struct {
    size_t x, y, width, height;
} YTMULogoInkBounds;

// Bounds of the visible glyphs after textStart, excluding transparent canvas
// padding. Keep this independent of UIImage.scale so 2x/3x assets agree.
static inline bool YTMUFindLogoTextBounds(const uint8_t *pixels, size_t width,
                                         size_t height, size_t stride,
                                         size_t textStart, YTMULogoInkBounds *bounds) {
    if (!pixels || !bounds || !width || !height || textStart >= width ||
        width > SIZE_MAX / 4 || stride < width * 4 || height > SIZE_MAX / stride) return false;
    size_t left = width, top = height, right = 0, bottom = 0;
    for (size_t y = 0; y < height; y++) {
        for (size_t x = textStart; x < width; x++) {
            if (pixels[y * stride + x * 4 + 3] <= 8) continue;
            if (x < left) left = x;
            if (x > right) right = x;
            if (y < top) top = y;
            if (y > bottom) bottom = y;
        }
    }
    if (left == width) return false;
    *bounds = (YTMULogoInkBounds){left, top, right - left + 1, bottom - top + 1};
    return true;
}
#endif
