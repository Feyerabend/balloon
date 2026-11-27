/* machine.h — the virtual machine's interface to its host.
 *
 * The host (host/host.js in the browser, tests/shot.c natively) calls
 * vm_init() once, posts input with vm_event(), and calls vm_frame() once per
 * display frame. When vm_frame() returns 1 the screen changed, and the host
 * copies vm_present() (RGBA, screen_w x screen_h) to its canvas.
 *
 * The screen is the Display: a 1-bit Form, as on the Alto and the Star,
 * which Smalltalk makes and draws on with BitBlt (vm/screen.h).
 *
 * Keep the EV_ and MOD_ constants in sync with host/host.js.
 */
#ifndef MACHINE_H
#define MACHINE_H

#include <stdint.h>

#ifdef __wasm__
#define VM_EXPORT(name) __attribute__((export_name(name)))
#else
#define VM_EXPORT(name)
#endif

/* The largest Display the buffers are sized for. The Alto's was 606x808,
 * the Star's 1024x808. */
#define SCREEN_MAX_W 2048
#define SCREEN_MAX_H 1600

enum {
    EV_NONE       = 0,
    EV_MOUSE_MOVE = 1,  /* a = x, b = y                                   */
    EV_MOUSE_DOWN = 2,  /* a = button: 0 red (left), 1 yellow, 2 blue     */
    EV_MOUSE_UP   = 3,  /* a = button                                     */
    EV_KEY_DOWN   = 4,  /* a = Unicode character, or a KEY_ code          */
    EV_KEY_UP     = 5,
};

/* The mouse buttons by their Smalltalk-80 names. */
enum { BUTTON_RED = 0, BUTTON_YELLOW = 1, BUTTON_BLUE = 2 };

#define MOD_CONTROL 0x01
#define MOD_META    0x02
#define MOD_COMMAND 0x04
#define MOD_SHIFT   0x10

int       vm_init(int width, int height);
void      vm_event(uint32_t type, int32_t a, int32_t b, uint32_t mods);
int       vm_frame(double now_ms);
void      vm_set_time(int32_t seconds_of_day);   /* the local time of day, before a frame */
void      vm_request_save(void);                 /* the page is hidden: save soon */
void      vm_set_edition(int32_t which);         /* 0 Smalltalk-80, 1 the Star desktop; before vm_init */
uint32_t *vm_present(void);

#endif
