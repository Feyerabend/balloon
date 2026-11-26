/* vm.c — the machine: the Display, the cursor, input, and the frame loop.
 *
 * vm_init() loads the kernel image (build/kernel.image, built from st/kernel
 * and compiled into this program by tools/embed.py) and sends it its start
 * message; each frame then runs the interpreter for a while. Transcript
 * output goes to the host's console. Smalltalk cannot draw yet (M4), so the
 * Display still shows the placeholder in vm/demo.c: a gray desktop and a
 * window you can drag, drawn with BitBlt.
 */
#include "machine.h"
#include "bitblt.h"
#include "interp.h"
#include "demo.h"
#include "kernel_image.h"

/* bytecodes run per frame, at most: few enough to keep the browser
 * responsive (some 20 ms in wasm), so that the kernel's start, which
 * compiles every method again, takes some 50 frames */
#define FRAME_BUDGET 500000

int screen_w, screen_h;

static uint16_t display_bits[(SCREEN_MAX_W / 16) * SCREEN_MAX_H];
static uint32_t present_buf[SCREEN_MAX_W * SCREEN_MAX_H];
form_t display;

/* The cursor is a 16x16 Form, as in Smalltalk-80 (class Cursor); the Alto
 * drew it in hardware over the Display, and so does vm_present(). */
static const uint16_t cursor_normal[16] = {
    0x8000, 0xC000, 0xE000, 0xF000, 0xF800, 0xFC00, 0xFE00, 0xF800,
    0xD800, 0x8C00, 0x0C00, 0x0600, 0x0600, 0x0300, 0x0300, 0x0000 };
static const uint16_t *cursor = cursor_normal;
int mouse_x, mouse_y;
static int dirty = 1;

VM_EXPORT("vm_init")
int vm_init(int width, int height)
{
    if (width < 64)  width = 64;
    if (height < 64) height = 64;
    if (width > SCREEN_MAX_W)  width = SCREEN_MAX_W;
    if (height > SCREEN_MAX_H) height = SCREEN_MAX_H;
    if (!image_load(kernel_image, kernel_image_size, OM_MAX_HEAP_WORDS, OM_MAX_OBJECTS)) return 0;
    interp_start();
    screen_w = width;
    screen_h = height;
    display.bits = display_bits;
    display.width = width;
    display.height = height;
    display.raster = (width + 15) / 16;
    demo_init(&display);
    dirty = 1;
    return 1;
}

VM_EXPORT("vm_width")  int vm_width(void)  { return screen_w; }
VM_EXPORT("vm_state")  int vm_state(void)  { return interp_state(); }
VM_EXPORT("vm_height") int vm_height(void) { return screen_h; }

VM_EXPORT("vm_event")
void vm_event(uint32_t type, int32_t a, int32_t b, uint32_t mods)
{
    if (type == EV_MOUSE_MOVE) {
        mouse_x = a;
        mouse_y = b;
        dirty = 1;
    }
    if (demo_event(&display, type, a, b, mods)) dirty = 1;
}

VM_EXPORT("vm_frame")
int vm_frame(double now_ms)
{
    (void)now_ms;
    if (interp_state() == RUN_RUNNING) interp_run(FRAME_BUDGET);
    int d = dirty;
    dirty = 0;
    return d;
}

VM_EXPORT("vm_present")
uint32_t *vm_present(void)
{
    /* RGBA in memory, little-endian: 0xAABBGGRR */
    const uint32_t black = 0xFF000000u, white = 0xFFFFFFFFu;
    for (int y = 0; y < screen_h; y++) {
        const uint16_t *row = display.bits + y * display.raster;
        uint32_t *out = present_buf + y * screen_w;
        for (int x = 0; x < screen_w; x++)
            out[x] = (row[x >> 4] & (0x8000u >> (x & 15))) ? black : white;
    }
    for (int y = 0; y < 16; y++) {
        int py = mouse_y + y;
        if (py < 0 || py >= screen_h) continue;
        for (int x = 0; x < 16; x++) {
            int px = mouse_x + x;
            if (px < 0 || px >= screen_w || !(cursor[y] & (0x8000u >> x))) continue;
            /* reverse what is under it, so that it shows on black too */
            uint32_t *p = present_buf + py * screen_w + px;
            *p = *p == black ? white : black;
        }
    }
    return present_buf;
}
