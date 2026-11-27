/* screen.c — the Display, the cursor and the input queue (see screen.h). */
#include "screen.h"

int screen_w, screen_h;
int mouse_x, mouse_y;
int sensor_x, sensor_y, sensor_buttons;
oop_t display_form = NIL_OOP;
int screen_dirty = 1;
uint32_t clock_ms;
uint32_t input_events;
int save_requested;
int32_t local_seconds;
int32_t edition;
int yield_requested;
int progress_done, progress_total;

/* The cursor until Smalltalk sets one: an arrow. */
uint16_t cursor_bits[16] = {
    0x8000, 0xC000, 0xE000, 0xF000, 0xF800, 0xFC00, 0xFE00, 0xF800,
    0xD800, 0x8C00, 0x0C00, 0x0600, 0x0600, 0x0300, 0x0300, 0x0000 };

#define MOUSE_EVENTS 256
static struct { int type, x, y, bit; } mouse_q[MOUSE_EVENTS];
static int mouse_head, mouse_count;

void mouse_event(int type, int x, int y, int bit)
{
    if (type == 1) { mouse_x = x; mouse_y = y; }
    /* a move after a move: only the last matters */
    if (type == 1 && mouse_count > 0) {
        int last = (mouse_head + mouse_count - 1) % MOUSE_EVENTS;
        if (mouse_q[last].type == 1) { mouse_q[last].x = x; mouse_q[last].y = y; return; }
    }
    if (mouse_count == MOUSE_EVENTS) {          /* far behind: drop the oldest */
        mouse_head = (mouse_head + 1) % MOUSE_EVENTS;
        mouse_count--;
    }
    int i = (mouse_head + mouse_count++) % MOUSE_EVENTS;
    mouse_q[i].type = type;
    mouse_q[i].x = x;
    mouse_q[i].y = y;
    mouse_q[i].bit = bit;
}

void sensor_advance(void)
{
    int moved = 0;
    while (mouse_count > 0) {
        int t = mouse_q[mouse_head].type;
        /* a change of the buttons waits until the moves before it are seen */
        if (t != 1 && moved) return;
        if (t == 1) {
            sensor_x = mouse_q[mouse_head].x;
            sensor_y = mouse_q[mouse_head].y;
            moved = 1;
        } else if (t == 2) {
            sensor_buttons |= mouse_q[mouse_head].bit;
        } else {
            sensor_buttons &= ~mouse_q[mouse_head].bit;
        }
        mouse_head = (mouse_head + 1) % MOUSE_EVENTS;
        mouse_count--;
        if (t != 1) return;
    }
}

#define KEYS 64
static uint32_t keys[KEYS];
static int key_head, key_count;

void screen_reset(void)
{
    display_form = NIL_OOP;
    screen_dirty = 1;
    key_head = key_count = 0;
    mouse_head = mouse_count = 0;
    sensor_buttons = 0;
    yield_requested = 0;
    progress_done = progress_total = 0;
}

void key_push(uint32_t ch)
{
    if (key_count == KEYS) return;          /* typed too far ahead: dropped */
    keys[(key_head + key_count++) % KEYS] = ch;
}

int key_pop(uint32_t *ch)
{
    if (!key_count) return 0;
    *ch = keys[key_head];
    key_head = (key_head + 1) % KEYS;
    key_count--;
    return 1;
}

void screen_present(uint32_t *rgba)
{
    /* RGBA in memory, little-endian: 0xAABBGGRR */
    const uint32_t black = 0xFF000000u, white = 0xFFFFFFFFu;
    int w = 0, h = 0, raster = 0;
    const uint16_t *bits = 0;
    if (om_is_object(display_form) && om_pointer_count(display_form) >= 3) {
        oop_t b = om_fetch(display_form, 0);
        oop_t fw = om_fetch(display_form, 1), fh = om_fetch(display_form, 2);
        if (om_is_object(b) && om_format(b) == FMT_WORDS && om_is_int(fw) && om_is_int(fh)) {
            w = om_int_value(fw);
            h = om_int_value(fh);
            raster = (w + 15) / 16;
            if (w < 0 || h < 0 || om_word_count(b) < (uint32_t)(raster * h)) w = h = 0;
            else bits = om_words(b);
        }
    }
    for (int y = 0; y < screen_h; y++) {
        uint32_t *out = rgba + y * screen_w;
        const uint16_t *row = y < h ? bits + y * raster : 0;
        for (int x = 0; x < screen_w; x++)
            out[x] = (row && x < w && (row[x >> 4] & (0x8000u >> (x & 15)))) ? black : white;
    }
    for (int y = 0; y < 16; y++) {
        int py = mouse_y + y;
        if (py < 0 || py >= screen_h) continue;
        for (int x = 0; x < 16; x++) {
            int px = mouse_x + x;
            if (px < 0 || px >= screen_w || !(cursor_bits[y] & (0x8000u >> x))) continue;
            /* reverse what is under it, so that it shows on black too */
            uint32_t *p = rgba + py * screen_w + px;
            *p = *p == black ? white : black;
        }
    }
}
