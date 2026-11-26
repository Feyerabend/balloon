/* demo.c — the M0 placeholder world: a gray desktop and one window.
 *
 * Press the red (left) button in the window's title bar and drag. The window
 * is a Form of its own; moving it repaints the desktop under its old place
 * and copies the Form to the new one, both with BitBlt. In M4 this becomes
 * Smalltalk (st/graphics, st/mvc) and this file goes away.
 */
#include "demo.h"
#include "machine.h"

#define WIN_W 320
#define WIN_H 200
#define TITLE_H 18

static uint16_t win_bits[((WIN_W + 15) / 16) * WIN_H];
static form_t win = { win_bits, WIN_W, WIN_H, (WIN_W + 15) / 16 };
static int win_x, win_y;
static int dragging, grab_x, grab_y;

static void frame_rect(form_t *f, int x, int y, int w, int h, int t)
{
    fill_rect(f, x, y, w, t, HALFTONE_BLACK, RULE_STORE);
    fill_rect(f, x, y + h - t, w, t, HALFTONE_BLACK, RULE_STORE);
    fill_rect(f, x, y, t, h, HALFTONE_BLACK, RULE_STORE);
    fill_rect(f, x + w - t, y, t, h, HALFTONE_BLACK, RULE_STORE);
}

static void draw_window_form(void)
{
    fill_rect(&win, 0, 0, WIN_W, WIN_H, HALFTONE_WHITE, RULE_STORE);
    frame_rect(&win, 0, 0, WIN_W, WIN_H, 2);
    fill_rect(&win, 0, 0, WIN_W, TITLE_H, HALFTONE_BLACK, RULE_STORE);
    /* the title bar's stripes, in the manner of the Star's */
    for (int y = 4; y < TITLE_H - 3; y += 3)
        fill_rect(&win, 8, y, WIN_W - 16, 1, HALFTONE_WHITE, RULE_STORE);
    /* every halftone, and every rule over them, in the window's body */
    const uint16_t *tones[] = { HALFTONE_LIGHT_GRAY, HALFTONE_GRAY, HALFTONE_DARK_GRAY, HALFTONE_BLACK };
    for (int i = 0; i < 4; i++)
        fill_rect(&win, 16 + i * 74, 32, 66, 66, tones[i], RULE_STORE);
    for (int r = 0; r < 16; r++)
        fill_rect(&win, 16 + r * 18, 120, 14, 60, HALFTONE_GRAY, r);
    frame_rect(&win, 14, 118, 290, 64, 1);
}

static void paint_desktop(form_t *d, int x, int y, int w, int h)
{
    fill_rect(d, x, y, w, h, HALFTONE_GRAY, RULE_STORE);
}

static void show_window(form_t *d)
{
    bitblt_t b = {
        .dest = d, .source = &win, .halftone = 0, .rule = RULE_STORE,
        .dest_x = win_x, .dest_y = win_y, .width = WIN_W, .height = WIN_H,
        .source_x = 0, .source_y = 0,
        .clip_x = 0, .clip_y = 0, .clip_width = d->width, .clip_height = d->height,
    };
    copy_bits(&b);
    /* a drop shadow */
    fill_rect(d, win_x + WIN_W, win_y + 4, 4, WIN_H, HALFTONE_BLACK, RULE_STORE);
    fill_rect(d, win_x + 4, win_y + WIN_H, WIN_W, 4, HALFTONE_BLACK, RULE_STORE);
}

void demo_init(form_t *d)
{
    draw_window_form();
    win_x = (d->width - WIN_W) / 2;
    win_y = (d->height - WIN_H) / 3;
    paint_desktop(d, 0, 0, d->width, d->height);
    show_window(d);
}

int demo_event(form_t *d, uint32_t type, int32_t a, int32_t b, uint32_t mods)
{
    (void)mods;
    if (type == EV_MOUSE_DOWN && a == BUTTON_RED) {
        if (mouse_x >= win_x && mouse_x < win_x + WIN_W && mouse_y >= win_y && mouse_y < win_y + TITLE_H) {
            dragging = 1;
            grab_x = mouse_x - win_x;
            grab_y = mouse_y - win_y;
        }
        return 0;
    }
    if (type == EV_MOUSE_UP) { dragging = 0; return 0; }
    if (type == EV_MOUSE_MOVE && dragging) {
        paint_desktop(d, win_x, win_y, WIN_W + 4, WIN_H + 4);
        win_x = a - grab_x;
        win_y = b - grab_y;
        show_window(d);
        return 1;
    }
    return 0;
}
