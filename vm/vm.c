/* vm.c — the machine as the browser sees it: start, input, frames, present.
 *
 * vm_init() loads the kernel image (build/kernel.image, built from st/ and
 * compiled into this program by tools/embed.py) and sends it its start
 * message. Each frame then runs the interpreter until Smalltalk yields
 * (System yield, waiting for the next frame) or a budget of bytecodes is
 * spent. Everything on the Display is drawn by Smalltalk, with BitBlt.
 */
#include "machine.h"
#include "interp.h"
#include "screen.h"
#include "kernel_image.h"

/* bytecodes run per frame, at most: few enough to keep the browser
 * responsive (some 20 ms in wasm), so that the kernel's start, which
 * compiles every method again, takes some 50 frames */
#define FRAME_BUDGET 500000

static uint32_t present_buf[SCREEN_MAX_W * SCREEN_MAX_H];

VM_EXPORT("vm_init")
int vm_init(int width, int height)
{
    if (width < 320)  width = 320;
    if (height < 240) height = 240;
    if (width > SCREEN_MAX_W)  width = SCREEN_MAX_W;
    if (height > SCREEN_MAX_H) height = SCREEN_MAX_H;
    screen_w = width;
    screen_h = height;
    screen_reset();
    if (!image_load(kernel_image, kernel_image_size, OM_MAX_HEAP_WORDS, OM_MAX_OBJECTS)) return 0;
    interp_start();
    return 1;
}

/* Resuming a snapshot: the host copies its header to vm_snapshot_header(),
 * its table to vm_table_ptr() and its heap to vm_heap_ptr(), each no larger
 * than the capacities, then calls vm_restore() in place of vm_init(). It
 * answers 0, having said why on the console, if the snapshot will not do;
 * the host then calls vm_init(). */
VM_EXPORT("vm_snapshot_header") void *vm_snapshot_header(void) { return snapshot_header(); }
VM_EXPORT("vm_snapshot_header_size") int vm_snapshot_header_size(void) { return (int)sizeof(snap_header_t); }
VM_EXPORT("vm_table_ptr") void *vm_table_ptr(void) { return om_table_bytes(); }
VM_EXPORT("vm_heap_ptr")  void *vm_heap_ptr(void)  { return om_heap_words(); }
VM_EXPORT("vm_table_capacity") int vm_table_capacity(void) { return (int)om_table_capacity(); }
VM_EXPORT("vm_heap_capacity")  int vm_heap_capacity(void)  { return (int)om_heap_capacity(); }

VM_EXPORT("vm_restore")
int vm_restore(int width, int height, int table_bytes, int heap_bytes)
{
    if (width < 320)  width = 320;
    if (height < 240) height = 240;
    if (width > SCREEN_MAX_W)  width = SCREEN_MAX_W;
    if (height > SCREEN_MAX_H) height = SCREEN_MAX_H;
    screen_w = width;
    screen_h = height;
    screen_reset();
    image_fingerprint = image_fingerprint_of(kernel_image, kernel_image_size);
    if (!snapshot_check_header((uint32_t)table_bytes, (uint32_t)heap_bytes)) return 0;
    return snapshot_restore();
}

/* The host's window changed size: the screen is now this large. Smalltalk
 * sees it (DisplayScreen screenExtent) and makes a new Display to fit. */
VM_EXPORT("vm_resize")
void vm_resize(int width, int height)
{
    if (width < 320)  width = 320;
    if (height < 240) height = 240;
    if (width > SCREEN_MAX_W)  width = SCREEN_MAX_W;
    if (height > SCREEN_MAX_H) height = SCREEN_MAX_H;
    screen_w = width;
    screen_h = height;
    screen_dirty = 1;
}

/* How far the start has come, in thousandths, while Smalltalk compiles
 * itself; and whether it has made its Display yet. */
VM_EXPORT("vm_progress")
int vm_progress(void)
{
    return progress_total > 0 ? (int)((int64_t)progress_done * 1000 / progress_total) : 0;
}

VM_EXPORT("vm_display_ready") int vm_display_ready(void) { return display_form != NIL_OOP; }

VM_EXPORT("vm_width")  int vm_width(void)  { return screen_w; }
VM_EXPORT("vm_height") int vm_height(void) { return screen_h; }
VM_EXPORT("vm_state")  int vm_state(void)  { return interp_state(); }

VM_EXPORT("vm_event")
void vm_event(uint32_t type, int32_t a, int32_t b, uint32_t mods)
{
    (void)mods;
    /* the host's buttons, left, middle, right, are the book's red, yellow, blue */
    static const int bit[3] = { 4, 2, 1 };
    switch (type) {
    case EV_MOUSE_MOVE:
        mouse_event(1, a, b, 0);
        screen_dirty = 1;
        break;
    case EV_MOUSE_DOWN:
        if (a >= 0 && a < 3) mouse_event(2, mouse_x, mouse_y, bit[a]);
        input_events++;
        break;
    case EV_MOUSE_UP:
        if (a >= 0 && a < 3) mouse_event(3, mouse_x, mouse_y, bit[a]);
        break;
    case EV_KEY_DOWN:
        if (a > 0 && a < 256) key_push((uint32_t)a);
        input_events++;
        break;
    }
}

/* The time of day, in seconds since local midnight: set by the host
 * before each frame (Time secondsOfDay, primitive 156). */
VM_EXPORT("vm_set_time")
void vm_set_time(int32_t seconds_of_day)
{
    local_seconds = seconds_of_day;
}

/* Which edition the page is: 0 Smalltalk-80, 1 the Star desktop
 * (System edition, primitive 157). Set before vm_init. */
/* The page is being hidden or closed: save soon (System saveRequested,
 * which the windows' process asks at every turn). */
VM_EXPORT("vm_request_save")
void vm_request_save(void)
{
    save_requested = 1;
}

VM_EXPORT("vm_set_edition")
void vm_set_edition(int32_t which)
{
    edition = which;
}

/* A frame: a slice of the machine, then whether the screen is to be shown
 * again. Only when the machine is done for the slice (it waits for the
 * next one): a slice that ran out of budget may have stopped half way
 * through drawing a window, and showing that would flicker. A long
 * computation is shown anyway, every HOLD_FRAMES frames (a quarter of a
 * second), to see how it goes. */
#define HOLD_FRAMES 15
static int held;

VM_EXPORT("vm_frame")
int vm_frame(double now_ms)
{
    clock_ms = (uint32_t)((uint64_t)now_ms & 0x3FFFFFFF);
    sensor_advance();    /* the next step of the mouse, for this frame */
    if (interp_state() == RUN_RUNNING) {
        interp_run(FRAME_BUDGET);
        if (!interp_slice_done() && held < HOLD_FRAMES) { held++; return 0; }
    }
    held = 0;
    int d = screen_dirty;
    screen_dirty = 0;
    return d;
}

VM_EXPORT("vm_present")
uint32_t *vm_present(void)
{
    screen_present(present_buf);
    return present_buf;
}
