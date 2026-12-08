#include <IOSurface/IOSurfaceRef.h>
#include <CoreFoundation/CoreFoundation.h>

#include <pthread.h>
#include <stdatomic.h>
#include <stdint.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/wait.h>
#include <time.h>
#include <unistd.h>

static atomic_int stopping;
static atomic_ullong operations[3];
static IOSurfaceRef shared_surface;

static CFNumberRef number(int32_t value) {
    return CFNumberCreate(NULL, kCFNumberSInt32Type, &value);
}

static IOSurfaceRef make_surface(unsigned seed) {
    CFMutableDictionaryRef props = CFDictionaryCreateMutable(
        NULL, 0, &kCFTypeDictionaryKeyCallBacks, &kCFTypeDictionaryValueCallBacks);
    if (!props) {
        return NULL;
    }
    int32_t width = 16 + (int32_t)(seed % 64);
    int32_t height = 16 + (int32_t)(seed % 32);
    int32_t bpe = 4;
    int32_t bpr = width * bpe;
    int32_t pixel_format = 'BGRA';
    CFNumberRef nw = number(width);
    CFNumberRef nh = number(height);
    CFNumberRef nbpe = number(bpe);
    CFNumberRef nbpr = number(bpr);
    CFNumberRef npf = number(pixel_format);
    CFDictionarySetValue(props, kIOSurfaceWidth, nw);
    CFDictionarySetValue(props, kIOSurfaceHeight, nh);
    CFDictionarySetValue(props, kIOSurfaceBytesPerElement, nbpe);
    CFDictionarySetValue(props, kIOSurfaceBytesPerRow, nbpr);
    CFDictionarySetValue(props, kIOSurfacePixelFormat, npf);
    IOSurfaceRef surface = IOSurfaceCreate(props);
    CFRelease(nw);
    CFRelease(nh);
    CFRelease(nbpe);
    CFRelease(nbpr);
    CFRelease(npf);
    CFRelease(props);
    return surface;
}

static void *creator(void *arg) {
    unsigned seed = (unsigned)(uintptr_t)arg;
    while (!atomic_load(&stopping)) {
        IOSurfaceRef surface = make_surface(seed++);
        if (surface) {
            IOSurfaceIncrementUseCount(surface);
            (void)IOSurfaceGetID(surface);
            IOSurfaceDecrementUseCount(surface);
            CFRelease(surface);
        }
        atomic_fetch_add(&operations[0], 1);
    }
    return NULL;
}

static void *locker(void *arg) {
    (void)arg;
    while (!atomic_load(&stopping)) {
        IOSurfaceRef surface = shared_surface;
        if (surface) {
            uint32_t seed = 0;
            if (IOSurfaceLock(surface, 0, &seed) == 0) {
                volatile uint32_t *base = IOSurfaceGetBaseAddress(surface);
                if (base) {
                    base[0] = seed;
                }
                IOSurfaceUnlock(surface, 0, &seed);
            }
            if (IOSurfaceLock(surface, kIOSurfaceLockReadOnly, &seed) == 0) {
                IOSurfaceUnlock(surface, kIOSurfaceLockReadOnly, &seed);
            }
        }
        atomic_fetch_add(&operations[1], 1);
    }
    return NULL;
}

static void *property(void *arg) {
    (void)arg;
    CFStringRef key = CFSTR("jb-research-race");
    int32_t value = 1;
    CFNumberRef number_value = number(value);
    while (!atomic_load(&stopping)) {
        IOSurfaceRef surface = shared_surface;
        if (surface) {
            IOSurfaceSetValue(surface, key, number_value);
            (void)IOSurfaceGetSeed(surface);
            IOSurfaceRemoveValue(surface, key);
            uint32_t old_state = 0;
            (void)IOSurfaceSetPurgeable(surface, kIOSurfacePurgeableVolatile, &old_state);
            (void)IOSurfaceSetPurgeable(surface, kIOSurfacePurgeableNonVolatile, &old_state);
        }
        atomic_fetch_add(&operations[2], 1);
    }
    CFRelease(number_value);
    return NULL;
}

static void run_exit_race(int seconds) {
    time_t end = time(NULL) + seconds;
    unsigned long children = 0;
    while (time(NULL) < end) {
        pid_t pid = fork();
        if (pid == 0) {
            shared_surface = make_surface(7);
            if (!shared_surface) {
                _exit(1);
            }
            pthread_t threads[4];
            pthread_create(&threads[0], NULL, creator, (void *)(uintptr_t)1);
            pthread_create(&threads[1], NULL, creator, (void *)(uintptr_t)2);
            pthread_create(&threads[2], NULL, locker, NULL);
            pthread_create(&threads[3], NULL, property, NULL);
            usleep(2000);
            _exit(0);
        }
        if (pid < 0) {
            perror("fork");
            break;
        }
        waitpid(pid, NULL, 0);
        children++;
    }
    printf("iosurface exit race complete: children=%lu\n", children);
}

int main(int argc, char **argv) {
    int seconds = argc > 1 ? atoi(argv[1]) : 10;
    if (seconds <= 0) {
        seconds = 10;
    }
    if (argc > 2 && strcmp(argv[2], "exit") == 0) {
        run_exit_race(seconds);
        return 0;
    }

    shared_surface = make_surface(7);
    if (!shared_surface) {
        fprintf(stderr, "IOSurfaceCreate failed\n");
        return 1;
    }

    pthread_t threads[8];
    int created = 0;
    for (int i = 0; i < 4; i++) {
        if (pthread_create(&threads[created++], NULL, creator, (void *)(uintptr_t)(i + 1)) != 0) {
            break;
        }
    }
    for (int i = 0; i < 2; i++) {
        if (pthread_create(&threads[created++], NULL, locker, NULL) != 0) {
            break;
        }
    }
    for (int i = 0; i < 2; i++) {
        if (pthread_create(&threads[created++], NULL, property, NULL) != 0) {
            break;
        }
    }

    sleep((unsigned)seconds);
    atomic_store(&stopping, 1);
    for (int i = 0; i < created; i++) {
        pthread_join(threads[i], NULL);
    }
    CFRelease(shared_surface);
    printf("iosurface race complete: create=%llu lock=%llu property=%llu\n",
           operations[0], operations[1], operations[2]);
    return 0;
}
