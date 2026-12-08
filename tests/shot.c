/* shot.c — native checks of the machine, without a browser.
 *
 *   ./build/shot out.ppm
 *
 * 1. BitBlt: every combination rule, with and without source and halftone,
 *    random rectangles, clipping, and overlapping copies within one Form,
 *    against a bit-at-a-time model of the Blue Book's definition.
 * 2. The screen: boots the machine with a screen, waits for Smalltalk to
 *    open its windows, drags the Transcript by its label, types into the
 *    Workspace and does it, makes an error and goes on, uses the yellow
 *    button's menu, and writes the Display (with the cursor) as a PPM for
 *    tools/ppm2png.py.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "machine.h"
#include "bitblt.h"
#include "interp.h"
#include "screen.h"

/* the kernel's Transcript, which vm_init() starts: kept, to wait on */
static char console[1 << 16];
static size_t console_len;

/* no snapshots kept here: only counted */
static int snapshots;
int host_snapshot(const void *h, uint32_t hn, const void *t, uint32_t tn, const void *p, uint32_t pn)
{
    (void)h; (void)hn; (void)t; (void)tn; (void)p; (void)pn;
    snapshots++;
    return 0;
}
void host_forget(void) {}

/* files, in memory: a few, for the File List */
#define MAX_FILES 8
static struct { char name[64]; uint32_t name_len; uint8_t *data; uint32_t size; } files[MAX_FILES];
static int nfiles;

static int find_file(const uint8_t *name, uint32_t n)
{
    for (int i = 0; i < nfiles; i++)
        if (files[i].name_len == n && !memcmp(files[i].name, name, n)) return i;
    return -1;
}

int32_t host_file(int32_t op, const uint8_t *name, uint32_t n, uint8_t *buf, uint32_t len)
{
    int i = op == FILE_NAMES ? -1 : find_file(name, n);
    switch (op) {
    case FILE_NAMES: {
        uint32_t total = 0;
        for (int k = 0; k < nfiles; k++) {
            if (buf && total + files[k].name_len + 1 <= len) {
                memcpy(buf + total, files[k].name, files[k].name_len);
                buf[total + files[k].name_len] = '\n';
            }
            total += files[k].name_len + 1;
        }
        return (int32_t)total;
    }
    case FILE_SIZE: return i < 0 ? -1 : (int32_t)files[i].size;
    case FILE_READ:
        if (i < 0) return 0;
        memcpy(buf, files[i].data, len < files[i].size ? len : files[i].size);
        return (int32_t)(len < files[i].size ? len : files[i].size);
    case FILE_WRITE:
        if (i < 0) {
            if (nfiles == MAX_FILES || n >= sizeof files[0].name) return 0;
            i = nfiles++;
            memcpy(files[i].name, name, n);
            files[i].name_len = n;
            files[i].data = 0;
        }
        free(files[i].data);
        files[i].data = malloc(len ? len : 1);
        memcpy(files[i].data, buf, len);
        files[i].size = len;
        return 1;
    case FILE_DELETE:
        if (i < 0) return 0;
        free(files[i].data);
        files[i] = files[--nfiles];
        return 1;
    case FILE_RENAME:
        if (i < 0 || len >= sizeof files[0].name || find_file(buf, len) >= 0) return 0;
        memcpy(files[i].name, buf, len);
        files[i].name_len = len;
        return 1;
    case FILE_EXPORT: return i >= 0;
    case FILE_PRINT: return i >= 0;
    }
    return 0;
}

/* No sound: each note is written to the console, where expect() finds it. */
int32_t host_sound(int32_t op, int32_t pitch, int32_t velocity, int32_t at_ms, int32_t length_ms)
{
    char line[64];
    (void)velocity; (void)at_ms;
    int n = op == SOUND_SILENCE ? snprintf(line, sizeof line, "sound: silence\n")
                                : snprintf(line, sizeof line, "sound: note %d for %d\n", pitch, length_ms);
    host_write(line, (uint32_t)n);
    return 1;
}

void host_write(const char *s, uint32_t n)
{
    if (console_len + n < sizeof console - 1) {
        memcpy(console + console_len, s, n);
        console_len += n;
        console[console_len] = 0;
    }
}

/* ---- the model ------------------------------------------------------- */

static int get_bit(const form_t *f, int x, int y)
{
    return (f->bits[y * f->raster + x / 16] >> (15 - x % 16)) & 1;
}

static void set_bit(form_t *f, int x, int y, int v)
{
    uint16_t m = (uint16_t)(0x8000u >> (x % 16));
    uint16_t *w = &f->bits[y * f->raster + x / 16];
    *w = v ? (*w | m) : (*w & ~m);
}

static void model_copy_bits(const bitblt_t *b, form_t *dest, const form_t *src_snapshot)
{
    for (int y = b->dest_y; y < b->dest_y + b->height; y++)
        for (int x = b->dest_x; x < b->dest_x + b->width; x++) {
            if (x < b->clip_x || x >= b->clip_x + b->clip_width) continue;
            if (y < b->clip_y || y >= b->clip_y + b->clip_height) continue;
            if (x < 0 || y < 0 || x >= dest->width || y >= dest->height) continue;
            int s = 1;
            if (b->source) {
                int sx = b->source_x + (x - b->dest_x), sy = b->source_y + (y - b->dest_y);
                if (sx < 0 || sy < 0 || sx >= src_snapshot->width || sy >= src_snapshot->height) continue;
                s = get_bit(src_snapshot, sx, sy);
            }
            if (b->halftone) s &= (b->halftone[y & 15] >> (15 - x % 16)) & 1;
            int d = get_bit(dest, x, y);
            set_bit(dest, x, y, (b->rule >> (3 - (2 * s + d))) & 1);
        }
}

/* ---- random forms ---------------------------------------------------- */

static form_t new_form(int w, int h)
{
    form_t f = { 0, w, h, (w + 15) / 16 };
    f.bits = calloc((size_t)f.raster * h, sizeof(uint16_t));
    for (int i = 0; i < f.raster * h; i++) f.bits[i] = (uint16_t)rand();
    return f;
}

static form_t clone_form(const form_t *f)
{
    form_t c = *f;
    size_t n = (size_t)f->raster * f->height * sizeof(uint16_t);
    c.bits = malloc(n);
    memcpy(c.bits, f->bits, n);
    return c;
}

/* Bits past a row's width belong to no pixel: compare only the pixels. */
static int same_pixels(const form_t *a, const form_t *b)
{
    for (int y = 0; y < a->height; y++)
        for (int x = 0; x < a->width; x++)
            if (get_bit(a, x, y) != get_bit(b, x, y)) return 0;
    return 1;
}

static int rnd(int lo, int hi) { return lo + rand() % (hi - lo + 1); }

static int check_bitblt(void)
{
    static uint16_t random_tone[16];
    for (int i = 0; i < 16; i++) random_tone[i] = (uint16_t)rand();
    const uint16_t *tones[] = { 0, HALFTONE_GRAY, random_tone };
    int failures = 0, runs = 0;

    for (int t = 0; t < 20000; t++) {
        int rule = t % 16;
        form_t dest = new_form(rnd(1, 90), rnd(1, 40));
        /* every fifth: a second Form sharing the destination's bits,
         * placed near it so that the copy overlaps itself */
        int same = t % 5 == 0;
        form_t src = same ? dest : new_form(rnd(1, 90), rnd(1, 40));
        int with_source = t % 7 != 3;
        bitblt_t b = {
            .dest = &dest, .source = with_source ? &src : 0,
            .halftone = tones[t % 3], .rule = rule,
            .dest_x = rnd(-20, 90), .dest_y = rnd(-10, 40),
            .width = rnd(0, 80), .height = rnd(0, 40),
            .source_x = rnd(-20, 90), .source_y = rnd(-10, 40),
            .clip_x = rnd(-10, 40), .clip_y = rnd(-5, 20),
            .clip_width = rnd(0, 100), .clip_height = rnd(0, 50),
        };
        if (same) {
            b.source_x = b.dest_x + rnd(-8, 8);
            b.source_y = b.dest_y + rnd(-4, 4);
        }
        form_t snapshot = clone_form(&src);
        form_t expect = clone_form(&dest);
        bitblt_t m = b;
        m.dest = &expect;
        model_copy_bits(&m, &expect, &snapshot);
        copy_bits(&b);
        runs++;
        if (!same_pixels(&dest, &expect)) {
            if (failures++ < 5)
                fprintf(stderr, "FAIL bitblt #%d: rule %d, %s, dest %dx%d at %d,%d size %dx%d src %d,%d src form %dx%d clip %d,%d %dx%d tone %d hassrc %d\n",
                        t, rule, same ? "same form" : "two forms", dest.width, dest.height,
                        b.dest_x, b.dest_y, b.width, b.height, b.source_x, b.source_y, src.width, src.height, b.clip_x, b.clip_y, b.clip_width, b.clip_height, t % 3, with_source);
        }
        free(snapshot.bits);
        free(expect.bits);
        if (!same) free(src.bits);
        free(dest.bits);
    }
    if (failures) { fprintf(stderr, "FAIL: %d of %d BitBlt checks\n", failures, runs); return 0; }
    printf("ok: %d BitBlt checks against the model (16 rules, clipping, overlaps)\n", runs);
    return 1;
}

/* ---- the screen ------------------------------------------------------ */

/* Run frames until the Transcript has said `text`, or give up. */
/* the host's clock: a frame is 16 ms, and the clock never goes back */
static double now_ms;

static int frames_until(const char *text, int max)
{
    for (int frames = 1; frames <= max; frames++) {
        vm_frame(now_ms += 16.0);
        if (strstr(console, text)) return frames;
        if (interp_state() != RUN_RUNNING) return 0;
    }
    return 0;
}

static void frames(int n)
{
    for (int i = 0; i < n; i++) vm_frame(now_ms += 16.0);
}

/* Press button b at (x, y), move to item k of the menu that opens (the
 * mouse is just above its first item, the items 13 apart), let go. */
static void menu_choose(int x, int y, int b, int k)
{
    vm_event(EV_MOUSE_MOVE, x, y, 0);
    frames(3);
    vm_event(EV_MOUSE_DOWN, b, 0, 0);
    frames(3);
    vm_event(EV_MOUSE_MOVE, x, y + 8 + (k - 1) * 13, 0);
    frames(3);
    vm_event(EV_MOUSE_UP, b, 0, 0);
}

static void key(int code)
{
    vm_event(EV_KEY_DOWN, code, 0, 0);
    frames(2);
}

static void type(const char *s)
{
    while (*s) key((unsigned char)*s++);
}

/* Run frames until the Transcript has said `text`; say what it said if not. */
static int expect(const char *text)
{
    if (strstr(console, text)) return 1;
    if (frames_until(text, 400)) return 1;
    fprintf(stderr, "FAIL: the Transcript did not say \"%s\"; it said:\n%s", text, console);
    return 0;
}

/* expect, in what the Transcript has said since since() */
static size_t since_at;
static void since(void) { since_at = console_len; }
static int expect_since(const char *text)
{
    for (int f = 0; f < 400; f++) {
        if (strstr(console + since_at, text)) return 1;
        vm_frame(now_ms += 16.0);
    }
    fprintf(stderr, "FAIL: the Transcript did not say \"%s\" again; it said:\n%s", text, console + since_at);
    return 0;
}

static int write_ppm(const char *path)
{
    const uint32_t *px = vm_present();
    FILE *f = fopen(path, "wb");
    if (!f) { perror(path); return 0; }
    fprintf(f, "P6\n%d %d\n255\n", screen_w, screen_h);
    for (int i = 0; i < screen_w * screen_h; i++) {
        unsigned char rgb[3] = { px[i] & 0xFF, (px[i] >> 8) & 0xFF, (px[i] >> 16) & 0xFF };
        fwrite(rgb, 1, 3, f);
    }
    fclose(f);
    return 1;
}

static int black_at(int x, int y)
{
    return (vm_present()[y * screen_w + x] & 0xFFFFFF) == 0;
}

/* A window's label bar is solid black; the gray background is half black:
 * look for 24 black pixels in a row, which only a bar has. */
static int bar_at(int x, int y)
{
    for (int i = 0; i < 24; i++) if (!black_at(x + i, y)) return 0;
    return 1;
}

/* The clock, at the top right (492 to 628 across, 22 to 172 down), is
 * drawn again by its process when the second changes. The host's clock
 * begins again at each visit: after a snapshot is resumed it is far
 * behind what a Delay waits for, which must not stop the clock. */
static unsigned clock_pixels(void)
{
    const uint32_t *px = vm_present();
    unsigned h = 2166136261u;
    for (int y = 40; y < 168; y++)
        for (int x = 496; x < 624; x++) h = (h ^ (px[y * screen_w + x] & 1)) * 16777619u;
    return h;
}

static int clock_goes_on(void)
{
    frames(20);
    unsigned before = clock_pixels();
    now_ms = 100.0;                                  /* the host's clock begins again */
    vm_set_time(10 * 3600 + 8 * 60 + 45);            /* and 15 seconds go by */
    frames(30);
    int moved = clock_pixels() != before;
    vm_set_time(10 * 3600 + 8 * 60 + 30);            /* back, for the picture */
    frames(30);
    if (!moved) { fprintf(stderr, "FAIL: the clock stopped when the host's clock began again\n"); return 0; }
    printf("ok: the clock goes on when the host's clock begins again, as after a snapshot resumed\n");
    return 1;
}

static int saves_seldom(void);
static int reframe_leaves_nothing(void);
static int menu_stays_in_front(void);
static void click(int x, int y);

static int write_screen(const char *path)
{
    if (!vm_init(640, 480)) { fprintf(stderr, "FAIL: vm_init\n"); return 0; }
    int n = frames_until("the desktop is open", 2000);
    if (!n) { fprintf(stderr, "FAIL: the desktop did not open\n%s", console); return 0; }
    printf("ok: the kernel started and opened the desktop in %d frames\n", n);
    frames(2);
    if (!clock_goes_on()) return 0;
    if (!reframe_leaves_nothing()) return 0;
    if (!menu_stays_in_front()) return 0;
    write_ppm("build/start.ppm");

    /* the Transcript window's title bar is black at its top left (24, 28);
     * drag it by (60, 40), with the mouse a frame at a time */
    if (!bar_at(26, 28)) { fprintf(stderr, "FAIL: no title bar at (30, 31)\n"); write_ppm(path); return 0; }
    vm_event(EV_MOUSE_MOVE, 40, 32, 0);
    frames(1);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0);
    frames(2);
    for (int i = 1; i <= 10; i++) {
        vm_event(EV_MOUSE_MOVE, 40 + i * 6, 32 + i * 4, 0);
        frames(1);
    }
    vm_event(EV_MOUSE_UP, 0, 0, 0);
    frames(3);
    if (!bar_at(86, 68) || bar_at(26, 28)) {
        fprintf(stderr, "FAIL: the window did not move by (60, 40)\n");
        write_ppm(path);
        return 0;
    }
    if (interp_state() != RUN_RUNNING) { fprintf(stderr, "FAIL: the desktop stopped\n%s", console); return 0; }
    printf("ok: the Transcript window dragged by its label\n");

    /* a quick drag, pressed, moved and let go between two frames, as a
     * fast hand does in the browser: back by (60, 40), and seen whole */
    vm_event(EV_MOUSE_MOVE, 100, 72, 0);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0);
    for (int i = 1; i <= 6; i++) vm_event(EV_MOUSE_MOVE, 100 - i * 10, 72 - i * 7 + (i == 6 ? 2 : 0), 0);
    vm_event(EV_MOUSE_UP, 0, 0, 0);
    frames(12);
    if (!bar_at(26, 28) || bar_at(86, 68)) {
        fprintf(stderr, "FAIL: a quick drag between two frames was lost\n");
        write_ppm(path);
        return 0;
    }
    printf("ok: a quick drag, all between two frames, moves the window all the way\n");
    /* and over to where the rest of the test expects it */
    vm_event(EV_MOUSE_MOVE, 40, 32, 0);
    frames(1);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0);
    vm_event(EV_MOUSE_MOVE, 100, 72, 0);
    vm_event(EV_MOUSE_UP, 0, 0, 0);
    frames(8);

    /* the Workspace: click below its text, to put the caret at the end */
    vm_event(EV_MOUSE_MOVE, 400, 440, 0);
    frames(2);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0);
    frames(2);
    vm_event(EV_MOUSE_UP, 0, 0, 0);
    frames(2);

    /* select all of the System Workspace's text (Escape), type an
     * expression over it and do it with Ctrl-D */
    key(27);
    type("Transcript show: 'six times seven is ', (6 * 7) printString; cr");
    key(4);
    if (!expect("six times seven is 42")) return 0;
    printf("ok: typed into the Workspace and did it\n");

    /* an error comes back to the windows, which go on */
    key(13);
    type("3 foo");
    key(4);
    if (!expect("Error: 3 does not understand #foo")) return 0;
    if (interp_state() != RUN_RUNNING) { fprintf(stderr, "FAIL: the error stopped the machine\n"); return 0; }
    frames(5);
    /* the debugger's window: its label bar is black at the top left */
    if (!bar_at(44, 36)) { fprintf(stderr, "FAIL: no debugger\n"); write_ppm(path); return 0; }
    write_ppm("build/notifier.ppm");
    printf("ok: an error opens a notifier, on the methods that were running\n");
    /* debug, its second item: the whole debugger */
    menu_choose(100, 80, 1, 2);
    frames(15);
    if (!bar_at(44, 36) || interp_state() != RUN_RUNNING) {
        fprintf(stderr, "FAIL: debug did not open the debugger\n%s", console);
        write_ppm(path);
        return 0;
    }
    write_ppm("build/debugger.ppm");
    printf("ok: debug, in the notifier, opens the debugger\n");
    /* step, the third item: on to the next message sent, in a new debugger */
    menu_choose(100, 80, 1, 3);
    frames(20);
    interp_trace = 0;
    if (!bar_at(44, 36) || interp_state() != RUN_RUNNING) {
        fprintf(stderr, "FAIL: step did not stop in a debugger\n%s", console);
        write_ppm(path);
        return 0;
    }
    write_ppm("build/step.ppm");
    printf("ok: step stops at the next message, in a debugger\n");
    /* the yellow button on its list of frames: proceed, the first item */
    menu_choose(100, 80, 1, 1);
    frames(5);
    if (bar_at(44, 36) || interp_state() != RUN_RUNNING) {
        fprintf(stderr, "FAIL: proceed did not close the debugger\n%s", console);
        write_ppm(path);
        return 0;
    }
    printf("ok: proceed closes the debugger, and the windows go on\n");
    vm_event(EV_MOUSE_MOVE, 400, 440, 0);     /* back into the Workspace */
    frames(3);

    /* the yellow button's menu, in Smalltalk-80's order: again, undo,
     * copy, cut, paste, do it; let go on do it, the sixth item */
    key(13);
    type("Transcript show: 'done from the menu'; cr");
    menu_choose(400, 300, 1, 6);
    if (!expect("done from the menu")) return 0;
    printf("ok: the yellow button's menu did it\n");

    /* print it: the value goes into the text, selected */
    key(13);
    type("12 factorial");
    key(16);
    frames(10);

    if (interp_state() != RUN_RUNNING) { fprintf(stderr, "FAIL: the machine stopped\n%s", console); return 0; }
    if (!write_ppm(path)) return 0;

    /* another error, and abandon, the debugger's second item */
    key(13);
    type("nil zork");
    key(4);
    if (!expect("Error: nil does not understand #zork")) return 0;
    frames(5);
    if (!bar_at(44, 36)) { fprintf(stderr, "FAIL: no second notifier\n"); return 0; }
    menu_choose(100, 80, 1, 3);
    frames(5);
    if (bar_at(44, 36) || interp_state() != RUN_RUNNING) {
        fprintf(stderr, "FAIL: abandon did not close the debugger\n%s", console);
        return 0;
    }
    printf("ok: abandon, in a notifier, goes back to the windows\n");

    /* a process in the background, ticking with a Delay, while the
     * windows go on taking keys */
    vm_event(EV_MOUSE_MOVE, 400, 440, 0);
    frames(3);
    key(13);
    type("[3 timesRepeat: [Transcript show: 'tick'; cr. (Delay forMilliseconds: 10) wait]] forkAt: 3");
    key(4);
    key(13);
    type("3 + 4");
    if (!expect("tick\ntick\ntick")) return 0;
    printf("ok: a process in the background ticks while the windows take keys\n");

    /* an error in a background process: it stops, the windows open a
     * debugger on it, and proceed lets it run to its end */
    key(13);
    type("[3 zork. Transcript show: 'after zork'; cr] fork");
    key(4);
    if (!expect("Error: 3 does not understand #zork")) return 0;
    frames(10);
    if (!bar_at(44, 36) || interp_state() != RUN_RUNNING) {
        fprintf(stderr, "FAIL: no debugger on the background process\n%s", console);
        write_ppm(path);
        return 0;
    }
    write_ppm("build/process.ppm");
    menu_choose(100, 80, 1, 1);
    if (!expect("after zork")) return 0;
    frames(5);
    if (bar_at(44, 36)) { fprintf(stderr, "FAIL: the debugger stayed\n"); return 0; }
    printf("ok: an error in a background process opens a debugger; proceed lets it finish\n");
    vm_event(EV_MOUSE_MOVE, 400, 440, 0);
    frames(3);

    /* a doIt that opens a window, with the mouse left in the Workspace:
     * the Inspector comes in front, wholly on the screen, and the
     * Workspace, behind it now, draws nothing over it */
    vm_event(EV_MOUSE_MOVE, 400, 440, 0);
    frames(3);
    key(13);
    type("#(3 4) inspect");
    key(4);
    key(13);
    type("3 + 4");
    frames(10);
    /* fitted at the mouse, 300 by 160, and moved onto the screen: its
     * label bar is at the top of (340, 320) */
    if (!bar_at(344, 320) || interp_state() != RUN_RUNNING) {
        fprintf(stderr, "FAIL: the Inspector is not in front, whole\n%s", console);
        write_ppm(path);
        return 0;
    }
    write_ppm("build/inspector.ppm");
    printf("ok: a doIt opens an Inspector in front, and the Workspace behind it leaves it be\n");

    /* a click (pressed and let go where it opened) leaves a menu open,
     * and a second click chooses: open workspace, the second item */
    vm_event(EV_MOUSE_MOVE, 626, 8, 0);
    frames(3);
    vm_event(EV_MOUSE_DOWN, 1, 0, 0);
    frames(2);
    vm_event(EV_MOUSE_UP, 1, 0, 0);
    frames(3);
    vm_event(EV_MOUSE_MOVE, 626, 8 + 8 + 13, 0);
    frames(3);
    vm_event(EV_MOUSE_DOWN, 1, 0, 0);
    frames(2);
    vm_event(EV_MOUSE_UP, 1, 0, 0);
    frames(10);
    if (!bar_at(202, 180) || interp_state() != RUN_RUNNING) {
        fprintf(stderr, "FAIL: a click, then a click, did not open a workspace\n%s", console);
        write_ppm(path);
        return 0;
    }
    printf("ok: a menu stays open after a click, and a second click chooses\n");

    /* the gray background's menu: open browser, its first item */
    menu_choose(626, 8, 1, 1);
    frames(20);
    /* a category (the third), a class, a protocol and a method, each the first */
    static const int clicks[4][2] = { { 40, 54 }, { 190, 32 }, { 340, 32 }, { 490, 32 } };
    for (int i = 0; i < 4; i++) {
        vm_event(EV_MOUSE_MOVE, clicks[i][0], clicks[i][1], 0);
        frames(3);
        vm_event(EV_MOUSE_DOWN, 0, 0, 0);
        frames(2);
        vm_event(EV_MOUSE_UP, 0, 0, 0);
        frames(20);
    }
    if (interp_state() != RUN_RUNNING) { fprintf(stderr, "FAIL: the browser stopped the machine\n%s", console); return 0; }
    write_ppm("build/browser.ppm");
    printf("ok: the System Browser, opened from the background's menu, showing a method\n");
    if (getenv("SHOT_CONSOLE")) fputs(console, stdout);
    printf("ok: the Display in %s\n", path);
    return saves_seldom();
}

/* Framing a window again while its scroll bar shows must leave nothing of
 * the old screen behind: the bar kept what was under it, and must not put
 * that back once the screen has been drawn again. The screen after it is
 * compared with the screen drawn afresh (restore display, on the gray). */
/* Frame the System Workspace (190, 214 to 610, 454 at the start) from
 * (x0, y0) to (x1, y1), with the mouse in its text at (mx, my) so that its
 * scroll bar shows; then move about in it and out onto the gray at
 * (gx, gy), and compare the screen with one drawn afresh. */
static int frame_and_compare(int mx, int my, int x0, int y0, int x1, int y1, int gx, int gy)
{
    vm_event(EV_MOUSE_MOVE, mx, my, 0);
    frames(10);
    menu_choose(mx, my, 2, 2);                       /* the blue menu: frame */
    frames(5);
    vm_event(EV_MOUSE_MOVE, x0, y0, 0); frames(3);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0); frames(3);
    vm_event(EV_MOUSE_MOVE, x1, y1, 0); frames(3);
    vm_event(EV_MOUSE_UP, 0, 0, 0); frames(10);
    vm_event(EV_MOUSE_MOVE, (x0 + x1) / 2, (y0 + y1) / 2, 0); frames(10);
    vm_event(EV_MOUSE_MOVE, gx, gy, 0); frames(20);
    size_t n = (size_t)screen_w * screen_h;
    uint32_t *after = malloc(n * sizeof *after);
    memcpy(after, vm_present(), n * sizeof *after);
    menu_choose(gx, gy, 1, 7);                       /* the gray's menu: restore display */
    frames(20);
    vm_event(EV_MOUSE_MOVE, gx, gy, 0);              /* the cursor where it was */
    frames(5);
    const uint32_t *fresh = vm_present();
    int diff = 0, bx0 = screen_w, by0 = screen_h, bx1 = -1, by1 = -1;
    for (size_t i = 0; i < n; i++)
        if (after[i] != fresh[i]) {
            int x = (int)(i % (size_t)screen_w), y = (int)(i / (size_t)screen_w);
            diff++;
            if (x < bx0) bx0 = x;
            if (y < by0) by0 = y;
            if (x > bx1) bx1 = x;
            if (y > by1) by1 = y;
        }
    if (diff) {
        fprintf(stderr, "  the pixels that differ are within %d,%d to %d,%d\n", bx0, by0, bx1, by1);
        FILE *f = fopen("build/reframe.ppm", "wb");
        if (f) {
            fprintf(f, "P6\n%d %d\n255\n", screen_w, screen_h);
            for (size_t i = 0; i < n; i++) { unsigned char rgb[3] = { after[i] & 0xFF, (after[i] >> 8) & 0xFF, (after[i] >> 16) & 0xFF }; fwrite(rgb, 1, 3, f); }
            fclose(f);
        }
        fprintf(stderr, "FAIL: after framing a window, %d pixels differ from the screen drawn afresh (build/reframe.ppm)\n", diff);
    }
    free(after);
    return diff == 0;
}

static int reframe_leaves_nothing(void)
{
    /* larger, then back where it was */
    if (!frame_and_compare(400, 380, 120, 60, 470, 420, 600, 300)) return 0;
    if (!frame_and_compare(300, 300, 190, 214, 610, 454, 420, 120)) return 0;
    printf("ok: framing a window while its scroll bar shows leaves nothing behind\n");
    return 1;
}

/* A menu held open over the clock while the second changes: the clock,
 * drawn by its own process, must not be drawn over the menu; once the
 * menu has gone, it shows the new time. */
static int menu_stays_in_front(void)
{
    size_t n = (size_t)screen_w * screen_h;
    vm_event(EV_MOUSE_MOVE, 470, 40, 0); frames(3);
    vm_event(EV_MOUSE_DOWN, 1, 0, 0); frames(10);       /* the gray's menu, over the clock */
    uint32_t *menu = malloc(n * sizeof *menu);
    memcpy(menu, vm_present(), n * sizeof *menu);
    vm_set_time(10 * 3600 + 8 * 60 + 40);                /* ten seconds on */
    frames(40);
    int diff = 0;
    for (size_t i = 0; i < n; i++) diff += menu[i] != vm_present()[i];
    vm_event(EV_MOUSE_MOVE, 470, 300, 0); frames(3);     /* off the menu, and let go: nothing */
    vm_event(EV_MOUSE_UP, 1, 0, 0); frames(20);
    int clock = 0;
    for (int y = 60; y < 160; y++) for (int x = 500; x < 620; x++) clock += menu[y * screen_w + x] != vm_present()[y * screen_w + x];
    free(menu);
    vm_set_time(10 * 3600 + 8 * 60 + 30);                /* back, for the pictures */
    frames(30);
    if (diff) { fprintf(stderr, "FAIL: %d pixels changed under an open menu\n", diff); return 0; }
    if (!clock) { fprintf(stderr, "FAIL: the clock was not drawn again after the menu\n"); return 0; }
    printf("ok: a menu stays in front while the clock goes on behind it, and the clock catches up after\n");
    return 1;
}

/* Saving: not for the mouse moving over the windows; five seconds after
 * a key, but then not again for thirty; and at once when the host asks
 * (the page is hidden). A second is 62.5 frames. */
static int saves_seldom(void)
{
    frames(40 * 63);                                 /* whatever was done before is saved */
    int n0 = snapshots;
    for (int i = 0; i < 600; i++) { vm_event(EV_MOUSE_MOVE, 100 + i % 400, 100 + i % 300, 0); frames(1); }
    frames(6 * 63);
    if (snapshots != n0) { fprintf(stderr, "FAIL: moving the mouse saved %d times\n", snapshots - n0); return 0; }
    vm_event(EV_MOUSE_MOVE, 600, 470, 0);            /* over the gray, away from the windows */
    frames(3);
    key(' ');
    frames(4 * 63);
    if (snapshots != n0) { fprintf(stderr, "FAIL: saved within five seconds of a key\n"); return 0; }
    frames(2 * 63);
    if (snapshots != n0 + 1) { fprintf(stderr, "FAIL: not saved five seconds after a key (%d)\n", snapshots - n0); return 0; }
    key(' ');
    frames(10 * 63);
    if (snapshots != n0 + 1) { fprintf(stderr, "FAIL: saved again within thirty seconds\n"); return 0; }
    key(' ');
    vm_request_save();
    frames(5);
    if (snapshots != n0 + 2) { fprintf(stderr, "FAIL: not saved when the host asked\n"); return 0; }
    printf("ok: saving: not for the mouse moving, five seconds after a key, not again within thirty, at once when asked\n");
    return 1;
}

/* The Star edition: select, DELETE and UNDO, MOVE into a folder and
 * UNDO, COPY onto the desktop, MOVE to the printer, OPEN from the keys
 * on the left. Icons are 88 apart across and 76 down from (96, 34); the
 * picture is 48 square, 12 in from the icon's left. */
static void click(int x, int y)
{
    vm_event(EV_MOUSE_MOVE, x, y, 0);
    frames(3);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0);
    frames(3);
    vm_event(EV_MOUSE_UP, 0, 0, 0);
    frames(3);
}

/* With STAR_PICTURES set, pictures of the Star for the documentation,
 * at points along the way: build/pictures/NAME.ppm. */
static void picture(const char *name)
{
    char path[256];
    if (!getenv("STAR_PICTURES")) return;
    frames(10);
    snprintf(path, sizeof path, "build/pictures/%s.ppm", name);
    write_ppm(path);
}

static int icon_x(int column) { return 96 + (column - 1) * 88 + 36; }
static int icon_y(int row) { return 34 + (row - 1) * 76 + 24; }

static int write_star(const char *path)
{
    vm_set_edition(1);
    if (!vm_init(640, 480)) { fprintf(stderr, "FAIL: vm_init\n"); return 0; }
    int ok = expect("the Star desktop is open");
    picture("star-desktop");
    click(icon_x(1), icon_y(2));                       /* Notes */
    ok &= expect("Notes, a document, is selected.");
    key(132);                                          /* DELETE (F5) */
    ok &= expect("Deleted Notes.");
    key(134);                                          /* UNDO (F7) */
    ok &= expect("Undone.");
    click(icon_x(1), icon_y(1));                       /* Welcome */
    key(130);                                          /* MOVE (F3) */
    ok &= expect("MOVE Welcome to where?");
    click(icon_x(1), icon_y(3));                       /* into Reports */
    ok &= expect("Welcome is in Reports");
    key(134);
    ok &= expect("Undone.");
    click(icon_x(1), icon_y(1));
    key(131);                                          /* COPY (F4) */
    click(420, 330);                                   /* onto the desktop */
    ok &= expect("Copied Welcome.");
    click(icon_x(1), icon_y(2));                       /* Notes */
    key(130);
    click(icon_x(2), icon_y(3));                       /* to the Printer */
    ok &= expect("Notes is sent to Printer.");
    click(icon_x(1), icon_y(3));                       /* Reports */
    click(36, 46);                                     /* the OPEN key, on the left */
    ok &= expect("Opened Reports.");
    frames(10);
    if (ok) printf("ok: the Star desktop: select, DELETE, UNDO, MOVE to a folder and the printer, COPY, OPEN\n");

    /* S1b: the windows share the right of the screen, from x 256 below
     * the message line; a header is 20 high, and a folder's first line
     * is 39 to 50 down. The keys on the left are 40 apart from y 30. */
    click(300, 44);                                    /* Quarterly report, in Reports */
    key(132);                                          /* DELETE, in the folder */
    ok &= expect("Deleted Quarterly report from Reports.");
    since();
    click(36, 30 + 6 * 40 + 16);                       /* the UNDO key: the folder has the focus */
    ok &= expect_since("Undone.");
    click(icon_x(1), icon_y(2));                       /* Notes, on the desktop */
    key(128);                                          /* OPEN */
    ok &= expect("Opened Notes.");
    type("Hi");                                        /* into Notes, which has the focus */
    key(134);                                          /* UNDO: of the text */
    ok &= expect("Took back the last change to the text of Notes.");
    click(icon_x(1), icon_y(2));                       /* Notes's icon: the desktop has the keys again */
    key(129);                                          /* PROPS: Notes's property sheet */
    ok &= expect("The properties of Notes:");
    for (int i = 0; i < 5; i++) key(8);
    type("Memo");
    key(13);                                           /* Return: Done */
    ok &= expect("Changed the properties of Memo.");
    since();
    key(134);                                          /* UNDO, on the desktop: the old name */
    ok &= expect_since("Undone.");
    click(400, 250);                                   /* into Notes's window, the second of two */
    type("Shown in bold, as its property sheet says.");
    key(27);                                           /* Escape: select all of it */
    key(129);                                          /* PROPS: the text's looks, in a third window from y 326 */
    ok &= expect("The properties of the text of Notes");
    click(378, 360);                                   /* Bold: On, the second choice of the first row */
    key(13);                                           /* Done */
    ok &= expect("Changed the properties of the text of Notes.");
    since();
    key(134);                                          /* UNDO: Notes has the focus again, and takes it back */
    ok &= expect_since("Took back the last change to the text of Notes.");
    key(133);                                          /* AGAIN: bold again */
    ok &= expect("Made the last change to the text again, in Notes.");

    /* S2c: a frame in Notes (the second of two windows, from y 249; its
     * text begins about y 303, the frame on the line after). */
    key(29);                                           /* the caret after the text */
    menu_choose(400, 300, 1, 7);                       /* the yellow menu: new frame */
    ok &= expect("A new frame:");
    click(400, 370);                                   /* the frame, selected: now draw in it */
    ok &= expect("Drawing with the Pen");
    vm_event(EV_MOUSE_MOVE, 350, 330, 0); frames(3);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0); frames(3);
    for (int i = 1; i <= 10; i++) { vm_event(EV_MOUSE_MOVE, 350 + i * 15, 330 + i * 9, 0); frames(2); }
    vm_event(EV_MOUSE_UP, 0, 0, 0); frames(5);
    key(129);                                          /* PROPS: the frame's sheet */
    ok &= expect("The properties of the frame in Notes");
    click(378, 360);                                   /* Tool: Line, the second choice of the first row */
    key(13);
    ok &= expect("Changed the properties of the frame in Notes.");
    since();
    key(134);                                          /* UNDO: the tool as it was */
    ok &= expect_since("Took back the last change to the text of Notes.");
    click(icon_x(1), icon_y(1));                       /* Welcome */
    key(128);
    ok &= expect("Opened Welcome.");
    frames(10);
    picture("star-documents");
    if (ok) printf("ok: Star windows: a folder's DELETE and UNDO, typing and UNDO in a document, a property sheet, a choice in it, and UNDO, AGAIN in the text, a frame drawn in\n");

    /* S2b: the printer. Welcome is printed, a page a second, in the
     * background; the printer's window (the third, from y 326) lists the
     * tray: Notes's page, printed before, then Welcome's. */
    click(icon_x(1), icon_y(1));                       /* Welcome */
    key(131);                                          /* COPY */
    click(icon_x(2), icon_y(3));                       /* to the Printer */
    ok &= expect("Welcome is sent to Printer.");
    ok &= expect("Printer: Welcome is printed,");
    click(icon_x(2), icon_y(3));
    key(128);                                          /* OPEN the printer */
    ok &= expect("Opened Printer.");
    click(300, 363);                                   /* the tray's second line: Welcome, page 1 */
    key(128);
    ok &= expect("Opened Welcome, page 1.");
    menu_choose(450, 420, 2, 1);                       /* the page's blue menu: Export */
    ok &= expect("Exported Welcome, page 1 as Welcome-1.pbm.");
    int f = find_file((const uint8_t *)"Welcome-1.pbm", 13), ink = 0;
    if (f < 0 || files[f].size < 11 + 42 * 432 || memcmp(files[f].data, "P4\n336 432\n", 11)) {
        fprintf(stderr, "FAIL: no page image Welcome-1.pbm of 336 by 432\n");
        ok = 0;
    } else {
        for (size_t i = 11; i < files[f].size; i++) ink += files[f].data[i] != 0;
        if (ink < 200) { fprintf(stderr, "FAIL: Welcome-1.pbm is nearly blank (%d bytes with ink)\n", ink); ok = 0; }
    }
    frames(10);

    /* The calculator, from the desktop, typed at: exact, 1/3*3 is 1 */
    click(icon_x(1), icon_y(4));
    key(128);
    ok &= expect("Opened Calculator.");
    type("1/3*3=");
    ok &= expect("Calculator: 1\n");
    type("2/3=");
    ok &= expect("Calculator: 0.6666666666666666");
    type("1.5+2.25=");
    ok &= expect("Calculator: 3.75");
    frames(10);
    if (ok) printf("ok: the calculator: 1/3*3 is 1, 2/3, 1.5+2.25\n");

    /* S3a: the Quote, its fields worked out from their formulas */
    click(icon_x(2), icon_y(4));
    key(128);
    ok &= expect("Opened Quote.");
    click(495, 437);                                   /* the price, in the third window */
    ok &= expect("The field price = 1250");
    click(495, 437);                                   /* again: its sheet, a third window; the Quote is the second */
    ok &= expect("The properties of the field price");
    click(450, 380);                                   /* the Formula box */
    for (int i = 0; i < 4; i++) key(8);
    type("1000");
    key(13);                                           /* Done */
    ok &= expect("Changed the properties of the field price.");
    frames(10);
    picture("star-quote");
    if (ok) printf("ok: the Quote: a field selected, its sheet, its formula changed, and the rest worked out again\n");
    if (ok) printf("ok: the printer: COPY to it prints in the background, the tray, a page opened and exported as an image (%d bytes with ink)\n", ink);

    /* S3b: the Customers record file, opened; the Quote filled in from it,
     * a quote for each customer in a folder by it; the folder printed. */
    click(icon_x(1), icon_y(5));
    key(128);
    ok &= expect("Opened Customers.");
    click(icon_x(2), icon_y(4));                       /* the Quote */
    key(131);                                          /* COPY */
    click(icon_x(1), icon_y(5));                       /* to Customers */
    ok &= expect("Filled in Quote from 4 records of Customers: the folder Quote for Customers is on the desktop.");
    click(icon_x(1) + 24, icon_y(5) + 24);             /* the folder, by Customers */
    ok &= expect("Quote for Customers, a folder, is selected.");
    key(130);                                          /* MOVE */
    click(icon_x(2), icon_y(3));                       /* to the Printer */
    ok &= expect("The documents of Quote for Customers are sent to Printer.");
    frames(700);
    ok &= expect("Printer: Quote, Ek is printed, 1 page");
    frames(10);
    picture("star-records");
    if (ok) printf("ok: a record file: opened, the Quote filled in from its records, a folder of quotes printed\n");

    /* S4a: the Sketch, a painting: a filled box painted in black, taken
     * back, and the painting copied into Notes. Its window is the third,
     * from y 326; the view's top is about 345, its left 257; the tools
     * are 25 by 21 apart, three to a row, the patterns below them; the
     * picture begins at 84 in. */
    click(icon_x(2), icon_y(5));
    key(128);
    ok &= expect("Opened Sketch.");
    click(257 + 4 + 12, 345 + 4 + 2 * 21 + 10);        /* the filled box, the seventh tool */
    click(257 + 4 + 9, 345 + 92 + 6);                  /* black, the first pattern */
    vm_event(EV_MOUSE_MOVE, 360, 370, 0); frames(3);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0); frames(3);
    vm_event(EV_MOUSE_MOVE, 400, 400, 0); frames(3);
    vm_event(EV_MOUSE_MOVE, 430, 430, 0); frames(3);
    vm_event(EV_MOUSE_UP, 0, 0, 0); frames(10);
    if (!black_at(395, 400) || !black_at(420, 420)) { fprintf(stderr, "FAIL: no black box was painted\n"); write_ppm("build/paint.ppm"); ok = 0; }
    key(134);                                          /* UNDO */
    ok &= expect("Took back the last stroke in Sketch.");
    click(icon_x(2), icon_y(5));
    key(131);                                          /* COPY the Sketch */
    click(icon_x(1), icon_y(2));                       /* to Notes */
    ok &= expect("A copy of Sketch is at the end of Notes.");
    frames(10);
    picture("star-paint");
    if (ok) printf("ok: a painting: a tool and a pattern chosen, a box painted, UNDO, and a copy into a document\n");

    /* S4b: the History stack: a button pressed goes to its card */
    click(icon_x(1), icon_y(6));
    key(128);
    ok &= expect("Opened History.");
    since();
    click(461, 335);                                   /* > in the header: the next card */
    ok &= expect_since("History: The Alto");
    vm_event(EV_MOUSE_MOVE, 450, 420, 0); frames(3);
    key(18); key(18);                                  /* scroll down to its buttons */
    since();
    click(475, 412);                                   /* the button Smalltalk-80 */
    ok &= expect_since("History: Smalltalk-80");
    click(545, 335);                                   /* Map, in the header */
    ok &= expect("The map of History");
    since();
    click(330, 352);                                   /* the map's first line, in the third window: Index */
    ok &= expect_since("History: Index");
    click(578, 181);                                   /* Edit, in the History's header, now the second window */
    ok &= expect("Editing History");
    frames(10);
    picture("star-cards");
    if (ok) printf("ok: a card stack: > to the next card, a button pressed, the map, a card chosen in it, Edit\n");

    /* S5.2: Ode to Joy, a score. Its window is the third, its view from
     * 257, 345; the score is drawn from 84 in and 2 down, its staff's top
     * line at 36, a step of the staff 4 pixels, its notes from 62 across,
     * 22 apart. */
    click(icon_x(2), icon_y(6));
    key(128);
    ok &= expect("Opened Ode to Joy.");
    since();
    click(341 + 106 + 4, 347 + 68 - 4);                /* the third note, F, selected */
    key(30);                                           /* up a step: G */
    ok &= expect_since("sound: note 67 for 250");
    key(134);                                          /* UNDO */
    ok &= expect("Took back the last change to Ode to Joy.");
    since();
    click(341 + 62 + 4, 347 + 68 - 16);                /* above the first note: a B after it */
    ok &= expect_since("sound: note 71 for 250");
    since();
    click(407, 335);                                   /* Play, in the header */
    ok &= expect_since("Playing Ode to Joy, from the note selected. STOP stops it.");
    ok &= expect_since("sound: note 71 for 450");
    key(135);                                          /* STOP */
    ok &= expect("Stopped the music.");
    key(29);                                           /* the next note selected: the new one shown as it is */
    frames(5);
    if (!black_at(341 + 84 + 4, 347 + 68 - 16)) { fprintf(stderr, "FAIL: the new note is not drawn\n"); write_ppm("build/score.ppm"); ok = 0; }
    click(icon_x(2), icon_y(6));
    key(131);                                          /* COPY the score */
    click(icon_x(2), icon_y(3));                       /* to the Printer */
    ok &= expect("Ode to Joy is sent to Printer.");
    frames(10);
    picture("star-score");
    if (ok) printf("ok: a score: a note selected, moved, UNDO, a note put, played and stopped, and printed\n");

    /* S5.3: a MIDI file comes among the files, as one dropped on the page
     * does: C, E and G, half a second each; the desktop finds it within a
     * second, and it is a score, selected, to be opened as a piano roll. */
    static const uint8_t arpeggio[] = {
        'M','T','h','d', 0,0,0,6, 0,0, 0,1, 0x01,0xF4,
        'M','T','r','k', 0,0,0,33,
        0x00, 0xFF,0x51,0x03, 0x07,0xA1,0x20,
        0x00, 0x90,60,80,  0x83,0x42, 60,0,
        0x32, 64,80,  0x83,0x42, 64,0,
        0x32, 67,80,  0x83,0x42, 67,0,
        0x00, 0xFF,0x2F,0x00 };
    vm_event(EV_MOUSE_MOVE, 160, 470, 0); frames(3);
    host_file(FILE_WRITE, (const uint8_t *)"Arpeggio.mid", 12, (uint8_t *)arpeggio, sizeof arpeggio);
    ok &= frames_until("Arpeggio, from the file Arpeggio.mid, is on the desktop: OPEN it for its piano roll.", 200);
    key(128);
    ok &= expect("Opened Arpeggio.");
    /* Its window is the third, the roll drawn from 259, 347: C4 to C5
     * and some room (56 to 72), three pixels a half step, the notes' bars
     * from 28 across, a pixel to 10 ms. E, at half a second: */
    #define ROLL_X(ms) (259 + 28 + (ms) / 10)
    #define ROLL_Y(p) (347 + (72 - (p)) * 3 + 8)
    since();
    click(ROLL_X(600), ROLL_Y(64));                    /* E selected */
    ok &= expect_since("sound: note 64 for 250");
    key(30);                                           /* a half step up */
    ok &= expect_since("sound: note 65 for 250");
    key(134);                                          /* UNDO */
    ok &= expect("Took back the last change to Arpeggio.");
    since();
    click(407, 335);                                   /* Play */
    ok &= expect_since("Playing Arpeggio, from the note selected. STOP stops it.");
    ok &= expect_since("sound: note 64 for 450");
    key(135);
    ok &= expect("Stopped the music.");
    since();
    vm_event(EV_MOUSE_MOVE, ROLL_X(600), ROLL_Y(64), 0); frames(3);
    vm_event(EV_MOUSE_DOWN, 0, 0, 0); frames(3);       /* E dragged later and up a whole step, shown selected, reversed */
    vm_event(EV_MOUSE_MOVE, ROLL_X(800), ROLL_Y(66), 0); frames(5);
    vm_event(EV_MOUSE_UP, 0, 0, 0); frames(5);
    ok &= expect_since("sound: note 66 for 250");
    if (!black_at(ROLL_X(1100), ROLL_Y(66) - 1) || black_at(ROLL_X(560), ROLL_Y(64))) {
        fprintf(stderr, "FAIL: the note dragged is not where it was taken\n"); write_ppm("build/roll.ppm"); ok = 0;
    }
    click(529, 335);                                   /* Export */
    ok &= expect("Exported Arpeggio as Arpeggio.mid, a MIDI file.");
    {
        uint8_t head[4] = {0};
        if (host_file(FILE_SIZE, (const uint8_t *)"Arpeggio.mid", 12, 0, 0) <= 14
            || host_file(FILE_READ, (const uint8_t *)"Arpeggio.mid", 12, head, 4) != 4 || memcmp(head, "MThd", 4)) {
            fprintf(stderr, "FAIL: Arpeggio.mid is not among the files as a MIDI file\n"); ok = 0;
        }
    }
    click(482, 335);                                   /* Notate: the roll written out as notes */
    ok &= expect("Notated Arpeggio from its performance, on a grid of eighths. UNDO takes it back.");
    frames(10);
    if (!black_at(341 + 62 + 4, 347 + 76)) {           /* C4, its first note, on a ledger line below */
        fprintf(stderr, "FAIL: the notes notated are not drawn\n"); write_ppm("build/notate.ppm"); ok = 0;
    }
    /* S5.4b: the second voice, from the palette (its last box), and a D
     * put in it at the beginning, its stem down beside the C's */
    click(257 + 4 + 37 + 18, 345 + 4 + 81 + 13);
    since();
    click(341 + 62 + 4, 347 + 72);
    ok &= expect_since("sound: note 62 for 250");
    frames(5);
    if (!black_at(341 + 62, 347 + 72 + 20)) {
        fprintf(stderr, "FAIL: the second voice's note is not drawn, its stem down\n"); write_ppm("build/notate.ppm"); ok = 0;
    }
    picture("star-notate");
    click(441, 181);                                   /* Roll, in Ode to Joy's header, now the second window */
    ok &= expect("The piano roll of Ode to Joy: its notes as played, 16 notes.");
    frames(10);
    picture("star-roll");
    if (ok) printf("ok: a MIDI file among the files is a score: its roll, a note raised, UNDO, played, dragged, exported, notated, a second voice; a score's roll\n");
    return ok && write_ppm(path);
}

int main(int argc, char **argv)
{
    if (argc > 2 && !strcmp(argv[1], "--star")) return write_star(argv[2]) ? 0 : 1;
    srand(1981);
    vm_set_time(10 * 3600 + 8 * 60 + 30);   /* 10:08:30, for a clock that looks the same every time */
    int ok = check_bitblt();
    ok &= write_screen(argc > 1 ? argv[1] : "build/shot.ppm");
    return ok ? 0 : 1;
}
