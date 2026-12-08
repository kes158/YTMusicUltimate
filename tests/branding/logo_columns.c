#include <assert.h>
#include <stdio.h>
#include <string.h>
#include "../../Source/Utils/YTMULogoColumns.h"

int main(void) {
    // Padding and antialiasing must not merge the Music circle with its text.
    uint8_t pixels[4 * 64] = {0}; // 4 rows, 12 pixels + 16 bytes row padding.
    YTMULogoColumnRanges r;
    for (size_t y = 0; y < 4; y++) {
        for (size_t x = 1; x < 5; x++) pixels[y * 64 + x * 4 + 3] = 255;
        pixels[y * 64 + 5 * 4 + 3] = 8;
        for (size_t x = 7; x < 12; x++) pixels[y * 64 + x * 4 + 3] = 255;
    }
    assert(YTMUFindLogoColumns(pixels, 12, 4, 64, &r));
    assert(r.iconStart == 1 && r.iconEnd == 5 && r.textStart == 7);
    // Modern navigation assets may contain only the circle, with no wordmark.
    memset(pixels, 0, sizeof(pixels));
    for (size_t x = 0; x < 12; x++) pixels[2 * 64 + x * 4 + 3] = 255;
    assert(YTMUFindLogoColumns(pixels, 12, 4, 64, &r));
    assert(r.iconStart == 0 && r.iconEnd == 12 && r.textStart == 12);
    // A shorter icon followed by a trailing margin still has no wordmark.
    pixels[2 * 64 + 11 * 4 + 3] = 0;
    assert(YTMUFindLogoColumns(pixels, 12, 4, 64, &r));
    assert(r.iconEnd == 11 && r.textStart == 12);
    memset(pixels, 0, sizeof(pixels));
    assert(!YTMUFindLogoColumns(pixels, 12, 4, 64, &r));
    assert(!YTMUFindLogoColumns(NULL, 12, 4, 64, &r));
    assert(!YTMUFindLogoColumns(pixels, 12, 4, 40, &r));
    assert(!YTMUFindLogoColumns(pixels, 0, 4, 64, &r));
    // Regression: the Premium canvas is 26 rows tall but its visible letters
    // are only 10 rows tall. Music letters occupy 18 rows. Scaling by canvas
    // height would leave Premium too small; ink bounds must produce 18/10.
    uint8_t music[26 * 160] = {0}, premium[26 * 240] = {0};
    for (size_t y = 4; y < 22; y++)
        for (size_t x = 10; x < 38; x++) music[y * 160 + x * 4 + 3] = 255;
    for (size_t y = 8; y < 18; y++)
        for (size_t x = 20; x < 55; x++) premium[y * 240 + x * 4 + 3] = 255;
    YTMULogoInkBounds m, p;
    assert(YTMUFindLogoTextBounds(music, 40, 26, 160, 10, &m));
    assert(YTMUFindLogoTextBounds(premium, 60, 26, 240, 20, &p));
    assert(m.y == 4 && m.height == 18 && m.width == 28);
    assert(p.y == 8 && p.height == 10 && p.width == 35);
    double scale = (double)m.height / p.height;
    assert(p.height * scale == m.height);
    assert(p.width * scale == 63); // Wider word, unchanged letter height.
    assert(!YTMUFindLogoTextBounds(premium, 60, 26, 240, 60, &p));
    assert(!YTMUFindLogoTextBounds(pixels, 12, 4, 64, 7, &p));
    puts("PASS: logo separation and matching visible glyph height despite transparent padding");
}
