/* demo.h — the M0 placeholder world, until the interpreter runs Smalltalk. */
#ifndef DEMO_H
#define DEMO_H

#include <stdint.h>
#include "bitblt.h"

void demo_init(form_t *display);
int  demo_event(form_t *display, uint32_t type, int32_t a, int32_t b, uint32_t mods);

#endif
