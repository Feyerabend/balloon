/* native.c — run an image from the command line, without a screen.
 *
 *   ./build/balloon [--stats] [--trace] [--gc-every N] [--gc-verify] [--heap WORDS]
 *                   [--snapshot FILE] [--files DIR] IMAGE
 *
 * Sends the image's start message and runs until it returns; Transcript
 * output goes to stdout. With --snapshot, Smalltalk snapshot saves the
 * machine in FILE, and if FILE holds a snapshot of IMAGE it is resumed
 * instead of starting IMAGE afresh. With --files, the machine's files
 * (FileDirectory, Disk) are the files of DIR; without, it has none. The exit status is 0 if the start method returned
 * or the image quit, and 1 if it halted on an error.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include <time.h>
#include <dirent.h>
#include "interp.h"
#include "screen.h"

static uint8_t *read_file(const char *path, uint32_t *size);

void host_write(const char *s, uint32_t n)
{
    fwrite(s, 1, n, stdout);
    fflush(stdout);
}

/* No sound here: each note is written to the console, its time counted
 * from the first note after the start or the last silence, so that a
 * test sees the same lines at every run. */
static int sound_from_set;
static int32_t sound_from;

int32_t host_sound(int32_t op, int32_t pitch, int32_t velocity, int32_t at_ms, int32_t length_ms)
{
    if (op == SOUND_SILENCE) { sound_from_set = 0; printf("sound: silence\n"); fflush(stdout); return 1; }
    if (op != SOUND_NOTE) return 0;
    if (!sound_from_set) { sound_from = at_ms; sound_from_set = 1; }
    printf("sound: note %d velocity %d at +%d for %d\n", pitch, velocity, at_ms - sound_from, length_ms);
    fflush(stdout);
    return 1;
}

/* --snapshot FILE: where Smalltalk snapshot saves, and what is resumed */
static const char *snapshot_path;

int host_snapshot(const void *header, uint32_t header_size, const void *table, uint32_t table_size,
                  const void *heap, uint32_t heap_size)
{
    if (!snapshot_path) return 0;
    FILE *f = fopen(snapshot_path, "wb");
    if (!f) { perror(snapshot_path); return 0; }
    int ok = fwrite(header, 1, header_size, f) == header_size
          && fwrite(table, 1, table_size, f) == table_size
          && fwrite(heap, 1, heap_size, f) == heap_size;
    ok &= fclose(f) == 0;
    return ok;
}

void host_forget(void)
{
    if (snapshot_path) remove(snapshot_path);
}

/* --files DIR: the machine's files, those of DIR whose names are plain
 * (no slash, not starting with a dot) */
static const char *files_dir;

static int file_path(char *path, size_t cap, const uint8_t *name, uint32_t n)
{
    if (!files_dir || n == 0 || n > 200 || name[0] == '.') return 0;
    for (uint32_t i = 0; i < n; i++) if (name[i] == '/' || name[i] == 0) return 0;
    int k = snprintf(path, cap, "%s/%.*s", files_dir, (int)n, (const char *)name);
    return k > 0 && (size_t)k < cap;
}

int32_t host_file(int32_t op, const uint8_t *name, uint32_t name_len, uint8_t *buf, uint32_t len)
{
    char path[1024], to[1024];
    if (op == FILE_NAMES) {
        DIR *d = files_dir ? opendir(files_dir) : 0;
        if (!d) return 0;
        uint32_t total = 0;
        struct dirent *e;
        while ((e = readdir(d))) {
            if (e->d_name[0] == '.') continue;
            uint32_t n = (uint32_t)strlen(e->d_name);
            if (buf && total + n + 1 <= len) { memcpy(buf + total, e->d_name, n); buf[total + n] = '\n'; }
            total += n + 1;
        }
        closedir(d);
        return (int32_t)total;
    }
    if (!file_path(path, sizeof path, name, name_len)) return op == FILE_SIZE ? -1 : 0;
    switch (op) {
    case FILE_SIZE: {
        FILE *f = fopen(path, "rb");
        if (!f) return -1;
        fseek(f, 0, SEEK_END);
        long n = ftell(f);
        fclose(f);
        return (int32_t)n;
    }
    case FILE_READ: {
        FILE *f = fopen(path, "rb");
        if (!f) return 0;
        size_t n = fread(buf, 1, len, f);
        fclose(f);
        return (int32_t)n;
    }
    case FILE_WRITE: {
        FILE *f = fopen(path, "wb");
        if (!f) return 0;
        int ok = fwrite(buf, 1, len, f) == len;
        return (fclose(f) == 0) & ok;
    }
    case FILE_DELETE: return remove(path) == 0;
    case FILE_RENAME: return file_path(to, sizeof to, buf, len) && rename(path, to) == 0;
    case FILE_EXPORT: return 1;     /* the files are out already, in DIR */
    case FILE_PRINT: return 1;      /* there is no printer here: the page is in DIR */
    }
    return 0;
}

/* Resume the snapshot at snapshot_path, if there is one that will do. */
static int resume_snapshot(void)
{
    uint32_t size;
    FILE *f = snapshot_path ? fopen(snapshot_path, "rb") : 0;
    if (!f) return 0;
    fclose(f);
    uint8_t *data = read_file(snapshot_path, &size);
    if (!data) return 0;
    snap_header_t *h = snapshot_header();
    if (size < sizeof *h) { free(data); host_write("snapshot: truncated\n", 20); return 0; }
    memcpy(h, data, sizeof *h);
    uint32_t table = h->om.fresh * 8, rest = size - (uint32_t)sizeof *h;
    if (rest < table) { free(data); host_write("snapshot: truncated\n", 20); return 0; }
    if (!snapshot_check_header(table, rest - table)) { free(data); return 0; }
    memcpy(om_table_bytes(), data + sizeof *h, table);
    memcpy(om_heap_words(), data + sizeof *h + table, rest - table);
    free(data);
    if (!snapshot_restore()) return 0;
    host_write("snapshot: resumed\n", 18);
    return 1;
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
        else if (!strcmp(argv[i], "--snapshot") && i + 1 < argc) snapshot_path = argv[++i];
        else if (!strcmp(argv[i], "--heap") && i + 1 < argc) heap = (uint32_t)atoi(argv[++i]);
        else if (!strcmp(argv[i], "--files") && i + 1 < argc) files_dir = argv[++i];
        else if (argv[i][0] != '-' && !path) path = argv[i];
        else { fprintf(stderr, "usage: %s [--stats] [--trace] [--gc-every N] [--gc-verify] [--heap WORDS] [--snapshot FILE] [--files DIR] IMAGE\n", argv[0]); return 2; }
    }
    if (!path) { fprintf(stderr, "usage: %s IMAGE\n", argv[0]); return 2; }

    uint32_t size;
    uint8_t *data = read_file(path, &size);
    if (!data) return 2;
    image_fingerprint = image_fingerprint_of(data, size);
    int resumed = resume_snapshot();
    if (!resumed && !image_load(data, size, heap, OM_MAX_OBJECTS)) return 2;
    free(data);

    clock_t t0 = clock();
    int state = resumed ? RUN_RUNNING : interp_start() ? RUN_RUNNING : interp_state();
    /* no screen here (screen_w is 0): a slice is a million bytecodes, or
     * less if every process waits for the next; the clock is real time */
    struct timespec t_start, t_now;
    clock_gettime(CLOCK_MONOTONIC, &t_start);
    while (state == RUN_RUNNING) {
        clock_gettime(CLOCK_MONOTONIC, &t_now);
        clock_ms = (uint32_t)(((t_now.tv_sec - t_start.tv_sec) * 1000 + (t_now.tv_nsec - t_start.tv_nsec) / 1000000) & 0x3FFFFFFF);
        time_t wall = time(0);
        struct tm *tm = localtime(&wall);
        local_seconds = tm->tm_hour * 3600 + tm->tm_min * 60 + tm->tm_sec;
        state = interp_run(1u << 20);
    }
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
