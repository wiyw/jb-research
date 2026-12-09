#include <stdio.h>
#include <string.h>

#include <CoreFoundation/CoreFoundation.h>
#include <CoreGraphics/CoreGraphics.h>
#include <CoreText/CoreText.h>

int main(int argc, char **argv) {
    if (argc < 2) {
        fprintf(stderr, "Usage: %s <font>\n", argv[0]);
        return 2;
    }

    CFURLRef url = CFURLCreateFromFileSystemRepresentation(
        NULL, (const UInt8 *)argv[1], strlen(argv[1]), false);
    if (!url) {
        return 2;
    }
    CFArrayRef descriptors = CTFontManagerCreateFontDescriptorsFromURL(url);
    CFRelease(url);
    if (!descriptors || CFArrayGetCount(descriptors) == 0) {
        printf("descriptor: refused\n");
        if (descriptors) {
            CFRelease(descriptors);
        }
        return 1;
    }

    CTFontDescriptorRef descriptor =
        (CTFontDescriptorRef)CFArrayGetValueAtIndex(descriptors, 0);
    CTFontRef font = CTFontCreateWithFontDescriptor(descriptor, 12, NULL);
    UniChar character = 'A';
    CGGlyph glyph = 0;
    Boolean mapped =
        CTFontGetGlyphsForCharacters(font, &character, &glyph, 1);
    printf("glyph=%u mapped=%d\n", glyph, mapped);

    CGPathRef path = CTFontCreatePathForGlyph(font, glyph, NULL);
    if (path) {
        CGRect box = CGPathGetBoundingBox(path);
        printf("path: %.2f %.2f %.2f %.2f\n",
               box.origin.x, box.origin.y, box.size.width, box.size.height);
        CGPathRelease(path);
    } else {
        printf("path: none\n");
    }

    CFRelease(font);
    CFRelease(descriptors);
    return 0;
}
