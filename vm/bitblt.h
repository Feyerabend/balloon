/* bitblt.h — Forms and BitBlt, as specified in the Blue Book
 * (Goldberg & Robson, Smalltalk-80, 1983, chapters 18 and 20).
 *
 * A Form is a rectangle of bits, stored row by row in 16-bit words, the most
 * significant bit leftmost. Rows start on a word boundary. A 1 bit is black.
 *
 * BitBlt combines a rectangle of a source Form, ANDed with a 16x16 halftone
 * pattern, into a destination Form under one of 16 combination rules, clipped
 * to a clipping rectangle. With no source the halftone alone is used; with no
 * halftone the source alone. Source and destination may be the same Form and
 * may overlap.
 */
#ifndef BITBLT_H
#define BITBLT_H

#include <stdint.h>

typedef struct {
    uint16_t *bits;
    int width, height;
    int raster;            /* words per row: (width + 15) / 16 */
} form_t;

/* The 16 combination rules: the bit of each rule for source s and
 * destination d is bit (3 - (2s + d)) of the rule number, as in the book. */
enum {
    RULE_CLEAR       = 0,   /* 0                 */
    RULE_AND         = 1,   /* s & d             */
    RULE_AND_NOT_D   = 2,   /* s & ~d            */
    RULE_STORE       = 3,   /* s                 */
    RULE_ERASE       = 4,   /* ~s & d            */
    RULE_KEEP        = 5,   /* d                 */
    RULE_REVERSE     = 6,   /* s ^ d             */
    RULE_UNDER       = 7,   /* s | d  (paint)    */
    RULE_NOR         = 8,   /* ~s & ~d           */
    RULE_EQV         = 9,   /* ~(s ^ d)          */
    RULE_NOT_D       = 10,  /* ~d                */
    RULE_OR_NOT_D    = 11,  /* s | ~d            */
    RULE_NOT_S       = 12,  /* ~s                */
    RULE_OR_NOT_S    = 13,  /* ~s | d            */
    RULE_NAND        = 14,  /* ~(s & d)          */
    RULE_SET         = 15,  /* 1                 */
};

typedef struct {
    form_t         *dest;
    form_t         *source;    /* NULL: the halftone alone          */
    const uint16_t *halftone;  /* 16 words, or NULL: the source alone */
    int rule;
    int dest_x, dest_y, width, height;
    int source_x, source_y;
    int clip_x, clip_y, clip_width, clip_height;
} bitblt_t;

void copy_bits(const bitblt_t *b);

/* Convenience: fill a rectangle of a Form with a halftone under a rule. */
void fill_rect(form_t *f, int x, int y, int w, int h, const uint16_t *halftone, int rule);

extern const uint16_t HALFTONE_BLACK[16], HALFTONE_WHITE[16],
                      HALFTONE_GRAY[16], HALFTONE_LIGHT_GRAY[16], HALFTONE_DARK_GRAY[16];

#endif
