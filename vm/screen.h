/* screen.h — what the machine shows and senses: the Display Form that
 * Smalltalk chose with beDisplay, the cursor, the mouse, the keyboard and
 * the clock. The host (vm/vm.c) fills in the input and presents the
 * Display; the primitives (vm/interp.c) read and set it. A host with no
 * screen (host/native.c) leaves screen_w at 0, and the screen primitives
 * fail there.
 */
#ifndef SCREEN_H
#define SCREEN_H

#include <stdint.h>
#include "om.h"

extern int screen_w, screen_h;      /* 0: no screen */
extern int mouse_x, mouse_y;         /* where the mouse is now: the cursor is drawn there */
/* What Smalltalk sees of the mouse (Sensor): the host's mouse events, in
 * the order they came, a step at a time (see sensor_advance), so that a
 * press and its release between two frames are both seen. */
extern int sensor_x, sensor_y;
extern int sensor_buttons;          /* the book's bits: red 4, yellow 2, blue 1 */
void mouse_event(int type, int x, int y, int bit);   /* type 1 move, 2 down, 3 up */
/* Take the next step of the queued mouse events into the Sensor's state:
 * moves up to the next change of the buttons, or that change alone. */
void sensor_advance(void);
extern oop_t display_form;          /* nil until beDisplay; a root of the collector */
extern uint16_t cursor_bits[16];
extern int screen_dirty;            /* the Display changed since the last present */
extern uint32_t clock_ms;           /* the host's clock, at the start of this frame */
extern uint32_t input_events;       /* buttons pressed and keys typed, since the start */
extern int save_requested;          /* the host asks for a snapshot (the page is hidden) */
extern int32_t edition;             /* what the page starts: 0 Smalltalk-80, 1 the Star desktop */
extern int32_t local_seconds;       /* the time of day where the person is, in seconds since midnight */
extern int yield_requested;         /* Smalltalk asked to wait for the next frame */
extern int progress_done, progress_total;   /* how far the start has come, for the host to show */

void screen_reset(void);
void key_push(uint32_t ch);
int  key_pop(uint32_t *ch);

/* Copy the Display, and the cursor over it, into an RGBA buffer of
 * screen_w x screen_h pixels. */
void screen_present(uint32_t *rgba);

#endif
