#include <mach/mach.h>
#include <mach/message.h>
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <unistd.h>

static mach_port_t gPool[16384];

static int make_pool(int n) {
    for (int i = 0; i < n; i++) {
        mach_port_t p = MACH_PORT_NULL;
        if (mach_port_allocate(mach_task_self(), MACH_PORT_RIGHT_RECEIVE, &p) != KERN_SUCCESS) return i;
        if (mach_port_insert_right(mach_task_self(), p, p, MACH_MSG_TYPE_MAKE_SEND) != KERN_SUCCESS) return i;
        gPool[i] = p;
    }
    return n;
}

int main(void) {
    int pool = make_pool(16384);
    printf("pool=%d\n", pool); fflush(stdout);

    mach_port_t rx = MACH_PORT_NULL;
    if (mach_port_allocate(mach_task_self(), MACH_PORT_RIGHT_RECEIVE, &rx) != KERN_SUCCESS) return 1;
    if (mach_port_insert_right(mach_task_self(), rx, rx, MACH_MSG_TYPE_MAKE_SEND) != KERN_SUCCESS) return 1;

    int ns[] = {2, 4, 8, 16, 32, 64, 128, 256, 512, 1024, 2048, 4096, 8192, 16384};
    for (size_t k = 0; k < sizeof(ns)/sizeof(ns[0]); k++) {
        int n = ns[k];
        if (n > pool) continue;
        size_t total = sizeof(mach_msg_header_t) + sizeof(mach_msg_body_t) + (size_t)n * sizeof(mach_msg_port_descriptor_t);
        unsigned char *buf = calloc(1, total);
        mach_msg_header_t *hdr = (mach_msg_header_t *)buf;
        mach_msg_body_t *body = (mach_msg_body_t *)(hdr + 1);
        mach_msg_port_descriptor_t *descs = (mach_msg_port_descriptor_t *)(body + 1);
        hdr->msgh_bits = MACH_MSGH_BITS(MACH_MSG_TYPE_COPY_SEND, 0) | MACH_MSGH_BITS_COMPLEX;
        hdr->msgh_size = (mach_msg_size_t)total;
        hdr->msgh_remote_port = rx;
        hdr->msgh_id = 0x504f5254;
        body->msgh_descriptor_count = (mach_msg_size_t)n;
        for (int i = 0; i < n; i++) {
            descs[i].name = gPool[i];
            descs[i].disposition = MACH_MSG_TYPE_COPY_SEND;
            descs[i].type = MACH_MSG_PORT_DESCRIPTOR;
        }
        printf("N=%d total=%zu desc_off=%zu\n", n, total, (size_t)((unsigned char *)descs - buf)); fflush(stdout);
        mach_msg_return_t skr = mach_msg(hdr, MACH_SEND_MSG, hdr->msgh_size, 0, MACH_PORT_NULL, 0, MACH_PORT_NULL);
        printf("N=%d send=0x%x\n", n, skr); fflush(stdout);
        if (skr == MACH_MSG_SUCCESS) {
            size_t rsz = 1024 * 1024;
            unsigned char *rb = calloc(1, rsz);
            mach_msg_header_t *rh = (mach_msg_header_t *)rb;
            mach_msg_return_t rkr = mach_msg(rh, MACH_RCV_MSG | MACH_RCV_TIMEOUT, 0, (mach_msg_size_t)rsz, rx, 1000, MACH_PORT_NULL);
            printf("N=%d recv=0x%x\n", n, rkr); fflush(stdout);
            if (rkr == MACH_MSG_SUCCESS) mach_msg_destroy(rh);
            free(rb);
        }
        free(buf);
        usleep(100000);
    }
    printf("done\n"); fflush(stdout);
    return 0;
}
