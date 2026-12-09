#include <stdio.h>
#include <stdlib.h>
#include <string.h>

#include <CoreFoundation/CoreFoundation.h>
#include <CoreMedia/CoreMedia.h>
#include <CoreVideo/CoreVideo.h>
#include <VideoToolbox/VideoToolbox.h>

static CMFormatDescriptionRef captured_format;

static void encoder_callback(void *refcon, void *frame_refcon, OSStatus status,
                             VTEncodeInfoFlags flags, CMSampleBufferRef sample) {
    (void)refcon;
    (void)frame_refcon;
    (void)flags;
    if (status != noErr || !sample) {
        return;
    }
    CMFormatDescriptionRef format = CMSampleBufferGetFormatDescription(sample);
    if (format && !captured_format) {
        captured_format = (CMFormatDescriptionRef)CFRetain(format);
    }
}

static int decode_counts(CMFormatDescriptionRef format) {
    size_t base_count = 0;
    int nal_length = 0;
    const uint8_t *vps = NULL;
    const uint8_t *sps = NULL;
    const uint8_t *pps = NULL;
    size_t vps_size = 0, sps_size = 0, pps_size = 0;

    if (CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(
            format, 0, &vps, &vps_size, &base_count, &nal_length) != noErr) {
        printf("parameter set extraction failed\n");
        return 1;
    }
    if (base_count < 3 ||
        CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(
            format, 1, &sps, &sps_size, NULL, NULL) != noErr ||
        CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(
            format, 2, &pps, &pps_size, NULL, NULL) != noErr) {
        printf("unexpected parameter set count: %zu\n", base_count);
        return 1;
    }
    printf("base parameter sets: count=%zu nal_length=%d vps=%zu sps=%zu pps=%zu\n",
           base_count, nal_length, vps_size, sps_size, pps_size);

    const int wanted[] = {3, 6, 24, 96, 384, 1536, 6144, 18432};
    const uint8_t *sets[3] = {vps, sps, pps};
    const size_t sizes[3] = {vps_size, sps_size, pps_size};

    for (size_t w = 0; w < sizeof(wanted) / sizeof(wanted[0]); w++) {
        int count = wanted[w];
        const uint8_t **pointers = calloc((size_t)count, sizeof(*pointers));
        size_t *lengths = calloc((size_t)count, sizeof(*lengths));
        if (!pointers || !lengths) {
            printf("count=%d allocation failed\n", count);
            free(pointers);
            free(lengths);
            continue;
        }
        for (int i = 0; i < count; i++) {
            pointers[i] = sets[i % 3];
            lengths[i] = sizes[i % 3];
        }

        CMFormatDescriptionRef fd = NULL;
        OSStatus fd_status = CMVideoFormatDescriptionCreateFromHEVCParameterSets(
            kCFAllocatorDefault, (size_t)count, pointers, lengths,
            (int32_t)nal_length, NULL, &fd);
        CMVideoDimensions dims = {0, 0};
        if (fd) {
            dims = CMVideoFormatDescriptionGetDimensions(fd);
        }
        printf("count=%d fd=0x%x dims=%dx%d", count, (unsigned)fd_status,
               dims.width, dims.height);

        if (fd_status == noErr && fd) {
            VTDecompressionSessionRef session = NULL;
            OSStatus session_status =
                VTDecompressionSessionCreate(kCFAllocatorDefault, fd, NULL, NULL,
                                             NULL, &session);
            printf(" session=0x%x", (unsigned)session_status);
            if (session) {
                VTDecompressionSessionInvalidate(session);
                CFRelease(session);
            }
            CFRelease(fd);
        }
        printf("\n");
        free(pointers);
        free(lengths);
    }
    return 0;
}

int main(void) {
    VTCompressionSessionRef encoder = NULL;
    OSStatus status = VTCompressionSessionCreate(
        kCFAllocatorDefault, 640, 480, kCMVideoCodecType_HEVC, NULL, NULL, NULL,
        encoder_callback, NULL, &encoder);
    printf("encoder create=0x%x\n", (unsigned)status);
    if (status != noErr || !encoder) {
        return 1;
    }

    CFBooleanRef false_value = kCFBooleanFalse;
    CFStringRef realtime_key = CFSTR("RealTime");
    VTSessionSetProperty(encoder, realtime_key, false_value);

    CVPixelBufferRef pixel = NULL;
    CVReturn pixel_status = CVPixelBufferCreate(
        kCFAllocatorDefault, 640, 480, kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange,
        NULL, &pixel);
    printf("pixel create=0x%x\n", (unsigned)pixel_status);
    if (pixel_status != kCVReturnSuccess || !pixel) {
        VTCompressionSessionInvalidate(encoder);
        CFRelease(encoder);
        return 1;
    }

    VTCompressionSessionPrepareToEncodeFrames(encoder);
    VTEncodeInfoFlags flags = 0;
    status = VTCompressionSessionEncodeFrame(
        encoder, pixel, CMTimeMake(0, 30), kCMTimeInvalid, NULL, NULL, &flags);
    printf("encode=0x%x\n", (unsigned)status);
    VTCompressionSessionCompleteFrames(encoder, kCMTimeInvalid);
    CVPixelBufferRelease(pixel);

    int rc = 1;
    if (captured_format) {
        rc = decode_counts(captured_format);
        CFRelease(captured_format);
    } else {
        printf("no format description captured\n");
    }

    VTCompressionSessionInvalidate(encoder);
    CFRelease(encoder);
    return rc;
}
