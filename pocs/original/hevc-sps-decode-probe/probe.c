#include <fcntl.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/stat.h>
#include <unistd.h>

#include <CoreFoundation/CoreFoundation.h>
#include <CoreMedia/CoreMedia.h>
#include <CoreVideo/CoreVideo.h>
#include <VideoToolbox/VideoToolbox.h>

static CMFormatDescriptionRef captured_format;
static uint8_t *captured_frame;
static size_t captured_size;
static int last_decode_status;
static int last_width;
static int last_height;
static int got_image;

static void decompression_callback(void *refcon, void *frame_refcon, OSStatus status,
                                   VTDecodeInfoFlags flags, CVImageBufferRef image,
                                   CMTime pts, CMTime duration) {
    (void)refcon;
    (void)frame_refcon;
    (void)flags;
    (void)pts;
    (void)duration;
    last_decode_status = (int)status;
    if (image) {
        last_width = (int)CVPixelBufferGetWidth((CVPixelBufferRef)image);
        last_height = (int)CVPixelBufferGetHeight((CVPixelBufferRef)image);
        got_image = 1;
    }
}

static void encoder_callback(void *refcon, void *frame_refcon, OSStatus status,
                             VTEncodeInfoFlags flags, CMSampleBufferRef sample) {
    (void)refcon;
    (void)frame_refcon;
    (void)flags;
    if (status != noErr || !sample) {
        return;
    }
    if (!captured_format) {
        CMFormatDescriptionRef format = CMSampleBufferGetFormatDescription(sample);
        if (format) {
            captured_format = (CMFormatDescriptionRef)CFRetain(format);
        }
    }
    if (!captured_frame) {
        CMBlockBufferRef block = CMSampleBufferGetDataBuffer(sample);
        if (block) {
            size_t length = CMBlockBufferGetDataLength(block);
            captured_frame = malloc(length);
            if (captured_frame &&
                CMBlockBufferCopyDataBytes(block, 0, length, captured_frame) == kCMBlockBufferNoErr) {
                captured_size = length;
            }
        }
    }
}

static int make_encoder(void) {
    VTCompressionSessionRef encoder = NULL;
    OSStatus status = VTCompressionSessionCreate(
        kCFAllocatorDefault, 640, 480, kCMVideoCodecType_HEVC, NULL, NULL, NULL,
        encoder_callback, NULL, &encoder);
    if (status != noErr || !encoder) {
        printf("encoder create=0x%x\n", (unsigned)status);
        return 1;
    }
    VTSessionSetProperty(encoder, CFSTR("RealTime"), kCFBooleanFalse);
    CVPixelBufferRef pixel = NULL;
    CVPixelBufferCreate(kCFAllocatorDefault, 640, 480,
                        kCVPixelFormatType_420YpCbCr8BiPlanarVideoRange, NULL, &pixel);
    if (!pixel) {
        CFRelease(encoder);
        return 1;
    }
    VTCompressionSessionPrepareToEncodeFrames(encoder);
    VTEncodeInfoFlags flags = 0;
    status = VTCompressionSessionEncodeFrame(
        encoder, pixel, CMTimeMake(0, 30), kCMTimeInvalid, NULL, NULL, &flags);
    VTCompressionSessionCompleteFrames(encoder, kCMTimeInvalid);
    CVPixelBufferRelease(pixel);
    VTCompressionSessionInvalidate(encoder);
    CFRelease(encoder);
    return status == noErr ? 0 : 1;
}

static int decode_case(int progress_fd, const uint8_t *vps, size_t vps_size,
                       const uint8_t *sps, size_t sps_size,
                       const uint8_t *pps, size_t pps_size, int nal_length,
                       int offset, uint16_t value) {
    uint8_t *patched = malloc(sps_size);
    if (!patched) {
        return 1;
    }
    memcpy(patched, sps, sps_size);
    if ((size_t)offset + 1 < sps_size) {
        patched[offset] = (uint8_t)(value >> 8);
        patched[offset + 1] = (uint8_t)(value & 0xff);
    }

    const uint8_t *sets[3] = {vps, patched, pps};
    const size_t sizes[3] = {vps_size, sps_size, pps_size};
    CMFormatDescriptionRef format = NULL;
    OSStatus fd_status = CMVideoFormatDescriptionCreateFromHEVCParameterSets(
        kCFAllocatorDefault, 3, sets, sizes, nal_length, NULL, &format);
    if (fd_status != noErr || !format) {
        dprintf(progress_fd, "offset=%d value=%u fd=0x%x\n", offset, value,
                (unsigned)fd_status);
        free(patched);
        return 0;
    }

    CMVideoDimensions dims = CMVideoFormatDescriptionGetDimensions(format);
    VTDecompressionSessionRef session = NULL;
    VTDecompressionOutputCallbackRecord record = {decompression_callback, NULL};
    OSStatus session_status =
        VTDecompressionSessionCreate(kCFAllocatorDefault, format, NULL, NULL, &record, &session);
    if (session_status != noErr || !session) {
        dprintf(progress_fd,
                "offset=%d value=%u fd=0 dims=%dx%d session=0x%x\n", offset, value,
                dims.width, dims.height, (unsigned)session_status);
        CFRelease(format);
        free(patched);
        return 0;
    }

    CMBlockBufferRef block = NULL;
    CMBlockBufferCreateWithMemoryBlock(kCFAllocatorDefault, captured_frame,
                                       captured_size, kCFAllocatorNull, NULL, 0,
                                       captured_size, 0, &block);
    CMSampleTimingInfo timing = {
        .duration = kCMTimeInvalid,
        .presentationTimeStamp = CMTimeMake(0, 30),
        .decodeTimeStamp = kCMTimeInvalid,
    };
    size_t sample_size = captured_size;
    CMSampleBufferRef sample = NULL;
    OSStatus sample_status = CMSampleBufferCreateReady(
        kCFAllocatorDefault, block, format, 1, 1, &timing, 1, &sample_size, &sample);

    dprintf(progress_fd,
            "offset=%d value=%u fd=0 dims=%dx%d session=0 sample=0x%x size=%zu\n",
            offset, value, dims.width, dims.height, (unsigned)sample_status,
            captured_size);
    fsync(progress_fd);

    if (sample_status == noErr && sample) {
        last_decode_status = -1;
        last_width = 0;
        last_height = 0;
        got_image = 0;
        OSStatus decode_status = VTDecompressionSessionDecodeFrame(session, sample, 0, NULL, NULL);
        VTDecompressionSessionWaitForAsynchronousFrames(session);
        dprintf(progress_fd,
                "offset=%d value=%u decode=0x%x cb=0x%x image=%d %dx%d\n", offset, value,
                (unsigned)decode_status, (unsigned)last_decode_status, got_image,
                last_width, last_height);
        fsync(progress_fd);
        CFRelease(sample);
    }
    if (block) {
        CFRelease(block);
    }
    VTDecompressionSessionInvalidate(session);
    CFRelease(session);
    CFRelease(format);
    free(patched);
    return 0;
}

int main(void) {
    if (make_encoder() != 0 || !captured_format || !captured_frame) {
        printf("encoder did not produce parameter sets and a frame\n");
        return 1;
    }
    printf("captured frame: %zu bytes\n", captured_size);

    const uint8_t *vps = NULL, *sps = NULL, *pps = NULL;
    size_t vps_size = 0, sps_size = 0, pps_size = 0;
    int nal_length = 0;
    if (CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(
            captured_format, 0, &vps, &vps_size, NULL, &nal_length) != noErr ||
        CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(
            captured_format, 1, &sps, &sps_size, NULL, NULL) != noErr ||
        CMVideoFormatDescriptionGetHEVCParameterSetAtIndex(
            captured_format, 2, &pps, &pps_size, NULL, NULL) != noErr) {
        printf("parameter set extraction failed\n");
        return 1;
    }
    printf("vps=%zu sps=%zu pps=%zu nal=%d\n", vps_size, sps_size, pps_size, nal_length);

    mkdir("/private/var/tmp/hevc-sps-decode", 0755);
    int progress_fd = open("/private/var/tmp/hevc-sps-decode/progress.txt",
                           O_WRONLY | O_CREAT | O_TRUNC, 0600);
    if (progress_fd >= 0) {
        dprintf(progress_fd, "vps=%zu sps=%zu pps=%zu nal=%d frame=%zu\n",
                vps_size, sps_size, pps_size, nal_length, captured_size);
        fsync(progress_fd);
    }

    static const uint16_t values[] = {1, 256, 1023, 1024, 8191, 65535};
    for (int offset = 19; offset <= 26; offset++) {
        for (size_t i = 0; i < sizeof(values) / sizeof(values[0]); i++) {
            decode_case(progress_fd, vps, vps_size, sps, sps_size, pps, pps_size,
                        nal_length, offset, values[i]);
        }
    }
    if (progress_fd >= 0) {
        dprintf(progress_fd, "done\n");
        fsync(progress_fd);
        close(progress_fd);
    }
    printf("sps sweep complete\n");
    free(captured_frame);
    CFRelease(captured_format);
    return 0;
}
