/* bitblt.c — BitBlt, after the Blue Book's copyBits (chapter 18).
 *
 * The book's version shifts and masks a word at a time with a "skew" and a
 * "preload", and picks its direction so that an overlapping copy within one
 * Form reads every source word before it is overwritten. This one keeps the
 * same results with a simpler loop: rows are visited in the safe vertical
 * order, and each row's source bits are first gathered, already aligned to
 * the destination's words, into a line buffer, so that a copy along one row
 * cannot overwrite its own source either.
 *
 * tests/shot.c checks every rule against a bit-at-a-time model of the book's
 * definition, with random rectangles, clipping and overlaps.
 */
#include "bitblt.h"
#include "machine.h"

const uint16_t HALFTONE_BLACK[16] = {
    0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF,
    0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF, 0xFFFF };
const uint16_t HALFTONE_WHITE[16] = { 0 };
const uint16_t HALFTONE_GRAY[16] = {
    0xAAAA, 0x5555, 0xAAAA, 0x5555, 0xAAAA, 0x5555, 0xAAAA, 0x5555,
    0xAAAA, 0x5555, 0xAAAA, 0x5555, 0xAAAA, 0x5555, 0xAAAA, 0x5555 };
const uint16_t HALFTONE_LIGHT_GRAY[16] = {
    0x8888, 0x0000, 0x2222, 0x0000, 0x8888, 0x0000, 0x2222, 0x0000,
    0x8888, 0x0000, 0x2222, 0x0000, 0x8888, 0x0000, 0x2222, 0x0000 };
const uint16_t HALFTONE_DARK_GRAY[16] = {
    0x7777, 0xFFFF, 0xDDDD, 0xFFFF, 0x7777, 0xFFFF, 0xDDDD, 0xFFFF,
    0x7777, 0xFFFF, 0xDDDD, 0xFFFF, 0x7777, 0xFFFF, 0xDDDD, 0xFFFF };

static uint16_t merge(int rule, uint16_t s, uint16_t d)
{
    uint16_t r = 0;
    if (rule & 8) r |= ~s & ~d;
    if (rule & 4) r |= ~s &  d;
    if (rule & 2) r |=  s & ~d;
    if (rule & 1) r |=  s &  d;
    return r;
}

/* 16 bits of a source row starting at bit x (which may be negative or run
 * past the row's end: the bits outside the row are 0). */
static uint16_t fetch16(const uint16_t *row, int raster, int x)
{
    int q = x >= 0 ? x / 16 : -((15 - x) / 16);
    int off = x - q * 16;
    uint32_t hi = (q >= 0 && q < raster) ? row[q] : 0;
    uint32_t lo = (q + 1 >= 0 && q + 1 < raster) ? row[q + 1] : 0;
    return (uint16_t)((((hi << 16) | lo) << off) >> 16);
}

static int max_i(int a, int b) { return a > b ? a : b; }
static int min_i(int a, int b) { return a < b ? a : b; }

void copy_bits(const bitblt_t *b)
{
    form_t *dest = b->dest, *src = b->source;
    if (!dest || !dest->bits) return;

    /* the clipping rectangle, within the destination */
    int cx0 = max_i(b->clip_x, 0), cy0 = max_i(b->clip_y, 0);
    int cx1 = min_i(b->clip_x + b->clip_width, dest->width);
    int cy1 = min_i(b->clip_y + b->clip_height, dest->height);

    int dx = b->dest_x, dy = b->dest_y, w = b->width, h = b->height;
    int sx = b->source_x, sy = b->source_y;

    if (dx < cx0) { sx += cx0 - dx; w -= cx0 - dx; dx = cx0; }
    if (dy < cy0) { sy += cy0 - dy; h -= cy0 - dy; dy = cy0; }
    if (dx + w > cx1) w = cx1 - dx;
    if (dy + h > cy1) h = cy1 - dy;

    /* and within the source */
    if (src) {
        if (sx < 0) { dx -= sx; w += sx; sx = 0; }
        if (sy < 0) { dy -= sy; h += sy; sy = 0; }
        if (sx + w > src->width)  w = src->width - sx;
        if (sy + h > src->height) h = src->height - sy;
    }
    if (w <= 0 || h <= 0) return;

    int first = dx / 16, last = (dx + w - 1) / 16;
    uint16_t left_mask  = (uint16_t)(0xFFFFu >> (dx % 16));
    uint16_t right_mask = (uint16_t)(0xFFFFu << (15 - (dx + w - 1) % 16));
    if (first == last) left_mask = right_mask = left_mask & right_mask;

    /* bottom-up when the source lies above the destination in the same bits
     * (two Forms may share one bitmap) */
    int up = src && src->bits == dest->bits && sy < dy;
    static uint16_t line[SCREEN_MAX_W / 16 + 2];

    for (int i = 0; i < h; i++) {
        int r = up ? h - 1 - i : i;
        uint16_t *drow = dest->bits + (dy + r) * dest->raster;
        uint16_t ht = b->halftone ? b->halftone[(dy + r) & 15] : 0xFFFF;

        if (src) {
            const uint16_t *srow = src->bits + (sy + r) * src->raster;
            for (int q = first; q <= last; q++)
                line[q - first] = fetch16(srow, src->raster, q * 16 + (sx - dx));
        }
        for (int q = first; q <= last; q++) {
            uint16_t s = (src ? line[q - first] : 0xFFFF) & ht;
            uint16_t mask = q == first ? left_mask : q == last ? right_mask : 0xFFFF;
            uint16_t d = drow[q];
            drow[q] = (uint16_t)((d & ~mask) | (merge(b->rule, s, d) & mask));
        }
    }
}

void fill_rect(form_t *f, int x, int y, int w, int h, const uint16_t *halftone, int rule)
{
    bitblt_t b = {
        .dest = f, .source = 0, .halftone = halftone, .rule = rule,
        .dest_x = x, .dest_y = y, .width = w, .height = h,
        .clip_x = 0, .clip_y = 0, .clip_width = f->width, .clip_height = f->height,
    };
    copy_bits(&b);
}
