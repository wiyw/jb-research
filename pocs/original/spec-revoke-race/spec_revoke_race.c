#include <fcntl.h>
#include <pthread.h>
#include <stdatomic.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <sys/ioctl.h>
#include <termios.h>
#include <time.h>
#include <unistd.h>

static atomic_int stopping;
static atomic_ullong ioctl_ops;
static atomic_ullong revoke_ops;
static int slave_fd = -1;
static char slave_path[128];

static void *ioctl_worker(void *arg) {
    (void)arg;
    while (!atomic_load(&stopping)) {
        struct termios term;
        struct winsize size;
        int available = 0;
        ioctl(slave_fd, TIOCGETA, &term);
        ioctl(slave_fd, TIOCGWINSZ, &size);
        ioctl(slave_fd, FIONREAD, &available);
        atomic_fetch_add(&ioctl_ops, 1);
    }
    return NULL;
}

static int open_pty(void) {
    int master = posix_openpt(O_RDWR | O_NOCTTY | O_NONBLOCK);
    if (master < 0) {
        return -1;
    }
    if (grantpt(master) != 0 || unlockpt(master) != 0) {
        close(master);
        return -1;
    }
    const char *name = ptsname(master);
    if (!name) {
        close(master);
        return -1;
    }
    snprintf(slave_path, sizeof(slave_path), "%s", name);
    slave_fd = open(slave_path, O_RDWR | O_NOCTTY | O_NONBLOCK);
    if (slave_fd < 0) {
        close(master);
        return -1;
    }
    return master;
}

int main(int argc, char **argv) {
    int seconds = argc > 1 ? atoi(argv[1]) : 30;
    if (seconds <= 0) {
        seconds = 30;
    }

    int master = open_pty();
    if (master < 0) {
        perror("pty");
        return 1;
    }
    printf("spec revoke race: slave=%s\n", slave_path);

    pthread_t workers[4];
    for (int i = 0; i < 4; i++) {
        if (pthread_create(&workers[i], NULL, ioctl_worker, NULL) != 0) {
            perror("pthread_create");
            return 1;
        }
    }

    time_t end = time(NULL) + seconds;
    while (time(NULL) < end) {
        revoke(slave_path);
        atomic_fetch_add(&revoke_ops, 1);
    }

    atomic_store(&stopping, 1);
    for (int i = 0; i < 4; i++) {
        pthread_join(workers[i], NULL);
    }
    close(slave_fd);
    close(master);
    printf("spec revoke race complete: ioctl=%llu revoke=%llu\n",
           ioctl_ops, revoke_ops);
    return 0;
}
