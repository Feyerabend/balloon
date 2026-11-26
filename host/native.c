/* native.c — run an image from the command line, without a screen.
 *
 *   ./build/balloon [--stats] [--trace] [--gc-every N] [--gc-verify] [--heap WORDS] IMAGE
 *
 * Sends the image's start message and runs until it returns; Transcript
 * output goes to stdout. The exit status is 0 if the start method returned
 * or the image quit, and 1 if it halted on an error.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include "interp.h"
#include "screen.h"

void host_write(const char *s, uint32_t n)
{
    fwrite(s, 1, n, stdout);
    fflush(stdout);
}

static uint8_t *read_file(const char *path, uint32_t *size)
{
    FILE *f = fopen(path, "rb");
    if (!f) { perror(path); return 0; }
    fseek(f, 0, SEEK_END);
    long n = ftell(f);
    fseek(f, 0, SEEK_SET);
    uint8_t *buf = malloc((size_t)n);
    if (!buf || fread(buf, 1, (size_t)n, f) != (size_t)n) { fclose(f); free(buf); return 0; }
    fclose(f);
    *size = (uint32_t)n;
    return buf;
}

int main(int argc, char **argv)
{
    int stats = 0;
    uint32_t heap = OM_MAX_HEAP_WORDS / 4;
    const char *path = 0;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--stats")) stats = 1;
        else if (!strcmp(argv[i], "--gc-every") && i + 1 < argc) om_gc_every = (uint32_t)atoi(argv[++i]);
        else if (!strcmp(argv[i], "--gc-verify")) om_gc_verify = 1;
        else if (!strcmp(argv[i], "--trace")) interp_trace = 1;
        else if (!strcmp(argv[i], "--heap") && i + 1 < argc) heap = (uint32_t)atoi(argv[++i]);
        else if (argv[i][0] != '-' && !path) path = argv[i];
        else { fprintf(stderr, "usage: %s [--stats] [--trace] [--gc-every N] [--gc-verify] [--heap WORDS] IMAGE\n", argv[0]); return 2; }
    }
    if (!path) { fprintf(stderr, "usage: %s IMAGE\n", argv[0]); return 2; }

    uint32_t size;
    uint8_t *data = read_file(path, &size);
    if (!data) return 2;
    if (!image_load(data, size, heap, OM_MAX_OBJECTS)) return 2;
    free(data);

    clock_t t0 = clock();
    int state = interp_start() ? RUN_RUNNING : interp_state();
    /* no screen here (screen_w is 0): System yield only ends a slice */
    while (state == RUN_RUNNING) state = interp_run(1u << 20);
    double secs = (double)(clock() - t0) / CLOCKS_PER_SEC;

    if (stats) {
        om_stats_t s = om_stats();
        fprintf(stderr, "%llu bytecodes in %.2f s (%.1f M/s); %u collections, %u objects freed; %u objects live\n",
                (unsigned long long)interp_bytecodes(), secs,
                secs > 0 ? interp_bytecodes() / secs / 1e6 : 0.0,
                s.collections, s.freed, s.objects);
    }
    return state == RUN_HALTED ? 1 : 0;
}
