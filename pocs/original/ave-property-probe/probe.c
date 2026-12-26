#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <CoreFoundation/CoreFoundation.h>
#include <CoreMedia/CoreMedia.h>
#include <CoreVideo/CoreVideo.h>
#include <VideoToolbox/VideoToolbox.h>

typedef struct {
    const char *name;
    int boolean;
} Property;

static const Property properties[] = {
    {"RealTime", 1},
    {"AllowFrameReordering", 1},
    {"EnableHardwareAcceleratedVideoEncoder", 1},
    {"RequireHardwareAcceleratedVideoEncoder", 1},
    {"EnableLowLatencyRateControl", 1},
    {"MaximizePowerEfficiency", 1},
    {"MaxKeyFrameInterval", 0},
    {"MaxKeyFrameIntervalDuration", 0},
    {"AverageBitRate", 0},
    {"ConstantBitRate", 0},
    {"Quality", 0},
    {"Priority", 0},
    {"ProfileLevel", 0},
    {"ExpectedFrameRate", 0},
    {"SourceFrameCount", 0},
    {"EncoderUsage", 0},
    {"RCMode", 0},
    {"NumberOfTemporalLayers", 0},
    {"NumberOfSlices", 0},
    {"DPBNumberOfFrames", 0},
    {"MaxAllowedFrameQP", 0},
    {"MinAllowedFrameQP", 0},
    {"FrameQP", 0},
    {"MaxReferenceFrames", 0},
    {"TemporalLayerCount", 0},
    {"BaseLayerFrameRate", 0},
    {"TemporalLayerFrameRate", 0},
    {"TemporalLayerBitRateRatio", 0},
    {"NumTemporalLayers", 0},
    {"NumSlices", 0},
    {"MaxNumSlices", 0},
    {"MCTFStrengthLevel", 0},
    {"MCTFStrengthLevelNum", 0},
    {"MCTFStrengthDelta", 0},
    {"MCTFEnableGating", 0},
    {"MCTFGatingType", 0},
    {"MCTFPreFiltAdjType", 0},
    {"MCTFEnableFeedback", 0},
    {"MCTFLatencyMode", 0},
    {"MCTFEdgeCount", 0},
    {"EnableMCTF", 1},
};

static CMVideoCodecType gCodec = kCMVideoCodecType_HEVC;

static CFStringRef cfstring(const char *name) {
    return CFStringCreateWithCString(NULL, name, kCFStringEncodingUTF8);
}

static int32_t set_number(VTCompressionSessionRef session, const char *name, int value) {
    CFStringRef key = cfstring(name);
    CFNumberRef number = CFNumberCreate(NULL, kCFNumberIntType, &value);
    int32_t status = VTSessionSetProperty(session, key, number);
    CFRelease(number);
    CFRelease(key);
    return status;
}

static int32_t set_boolean(VTCompressionSessionRef session, const char *name, int value) {
    CFStringRef key = cfstring(name);
    int32_t status = VTSessionSetProperty(session, key, value ? kCFBooleanTrue : kCFBooleanFalse);
    CFRelease(key);
    return status;
}

static void print_readback(VTCompressionSessionRef session, const char *name) {
    CFStringRef key = cfstring(name);
    CFTypeRef value = NULL;
    OSStatus status = VTSessionCopyProperty(session, key, kCFAllocatorDefault, &value);
    if (status == noErr && value) {
        CFStringRef description = CFCopyDescription(value);
        char buffer[256] = {0};
        if (description) {
            CFStringGetCString(description, buffer, sizeof(buffer), kCFStringEncodingUTF8);
            CFRelease(description);
        }
        printf(" readback=%s", buffer);
        CFRelease(value);
    } else {
        printf(" readback=0x%x", (unsigned)status);
    }
    CFRelease(key);
}

static VTCompressionSessionRef new_session(void) {
    VTCompressionSessionRef session = NULL;
    OSStatus status = VTCompressionSessionCreate(
        kCFAllocatorDefault, 1280, 720, gCodec, NULL, NULL, NULL,
        NULL, NULL, &session);
    if (status != noErr) {
        printf("session create=0x%x\n", (unsigned)status);
        return NULL;
    }
    return session;
}

static int sweep(void) {
    static const int values[] = {0, 1, 2, 7, 8, 16, 64, 256, 65535, -1};
    for (size_t p = 0; p < sizeof(properties) / sizeof(properties[0]); p++) {
        VTCompressionSessionRef session = new_session();
        if (!session) return 1;
        printf("== %s ==\n", properties[p].name);
        if (strstr(properties[p].name, "MCTF") && strcmp(properties[p].name, "EnableMCTF") != 0) {
            printf("  EnableMCTF pre=0x%x\n",
                   (unsigned)set_boolean(session, "EnableMCTF", 1));
        }
        for (size_t v = 0; v < sizeof(values) / sizeof(values[0]); v++) {
            int32_t status;
            if (properties[p].boolean) {
                status = set_boolean(session, properties[p].name, values[v] != 0);
            } else {
                status = set_number(session, properties[p].name, values[v]);
            }
            printf("  value=%d status=0x%x", values[v], (unsigned)status);
            print_readback(session, properties[p].name);
            printf("\n");
        }
        VTCompressionSessionInvalidate(session);
        CFRelease(session);
    }
    return 0;
}

static int sweep_file(const char *path) {
    static const int values[] = {0, 1, 7, 8, 16, 64, 256, 65535, -1};
    FILE *handle = fopen(path, "r");
    if (!handle) {
        perror(path);
        return 1;
    }
    char name[256];
    while (fgets(name, sizeof(name), handle)) {
        name[strcspn(name, "\r\n")] = 0;
        if (!name[0]) {
            continue;
        }
        VTCompressionSessionRef session = new_session();
        if (!session) {
            printf("%s session failed\n", name);
            continue;
        }
        if (strstr(name, "MCTF") && strcmp(name, "EnableMCTF") != 0) {
            set_boolean(session, "EnableMCTF", 1);
        }
        for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
            if (set_number(session, name, values[i]) == noErr) {
                printf("%s value=%d accepted\n", name, values[i]);
            }
        }
        VTCompressionSessionInvalidate(session);
        CFRelease(session);
    }
    fclose(handle);
    return 0;
}

static void encode_callback(void *refcon, void *frame_refcon, OSStatus status,
                            VTEncodeInfoFlags flags, CMSampleBufferRef sample) {
    (void)refcon;
    (void)frame_refcon;
    (void)status;
    (void)flags;
    (void)sample;
}

static int fire(const char *name, int value) {
    VTCompressionSessionRef session = NULL;
    OSStatus status = VTCompressionSessionCreate(
        kCFAllocatorDefault, 1280, 720, gCodec, NULL, NULL, NULL,
        encode_callback, NULL, &session);
    printf("session create=0x%x\n", (unsigned)status);
    if (status != noErr || !session) return 1;

    printf("base EncoderUsage=0x%x RCMode=0x%x\n",
           (unsigned)set_number(session, "EncoderUsage", 1),
           (unsigned)set_number(session, "RCMode", 20));
    if (strstr(name, "MCTF") && strcmp(name, "EnableMCTF") != 0) {
        printf("base EnableMCTF=0x%x\n", (unsigned)set_boolean(session, "EnableMCTF", 1));
    }
    int32_t set_status = set_number(session, name, value);
    printf("target %s=%d status=0x%x\n", name, value, (unsigned)set_status);
    if (set_status != noErr) {
        VTCompressionSessionInvalidate(session);
        CFRelease(session);
        return 0;
    }

    CFMutableDictionaryRef empty = CFDictionaryCreateMutable(
        NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    const void *keys[] = {kCVPixelBufferIOSurfacePropertiesKey};
    const void *values[] = {empty};
    CFDictionaryRef attrs = CFDictionaryCreate(
        NULL, keys, values, 1, &kCFTypeDictionaryKeyCallBacks,
        &kCFTypeDictionaryValueCallBacks);
    CVPixelBufferRef pixel = NULL;
    CVReturn pixel_status = CVPixelBufferCreate(
        kCFAllocatorDefault, 1280, 720, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
        attrs, &pixel);
    CFRelease(attrs);
    CFRelease(empty);
    printf("pixel create=0x%x\n", (unsigned)pixel_status);
    if (pixel_status != kCVReturnSuccess || !pixel) {
        VTCompressionSessionInvalidate(session);
        CFRelease(session);
        return 1;
    }

    VTCompressionSessionPrepareToEncodeFrames(session);
    VTEncodeInfoFlags flags = 0;
    for (int i = 0; i < 4; i++) {
        status = VTCompressionSessionEncodeFrame(
            session, pixel, CMTimeMake(i, 30), kCMTimeInvalid, NULL, NULL, &flags);
        printf("encode[%d]=0x%x\n", i, (unsigned)status);
        if (status != noErr) break;
    }
    VTCompressionSessionCompleteFrames(session, kCMTimeInvalid);
    printf("survived\n");
    CVPixelBufferRelease(pixel);
    VTCompressionSessionInvalidate(session);
    CFRelease(session);
    return 0;
}

int main(int argc, char **argv) {
    int arg = 1;
    if (argc > 1 && strcmp(argv[1], "--av1") == 0) {
        gCodec = kCMVideoCodecType_AV1;
        arg = 2;
    }
    if (argc - arg == 3 && strcmp(argv[arg], "--fire") == 0) {
        return fire(argv[arg + 1], atoi(argv[arg + 2]));
    }
    if (argc - arg == 2 && strcmp(argv[arg], "--props") == 0) {
        return sweep_file(argv[arg + 1]);
    }
    if (argc == arg) {
        return sweep();
    }
    fprintf(stderr, "Usage: %s [--av1] [--fire PROPERTY VALUE]\n", argv[0]);
    return 2;
}
