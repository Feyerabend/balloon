/* image.c — loading an image.
 *
 * An image is a sequence of objects in the order of their oops: the k-th
 * object (from 0) becomes oop 2(k+1). The first four are nil, false, true
 * and the special objects Array. All numbers are 32-bit little-endian.
 *
 *   "BLN0"  version (1)  object count
 *   then for each object:
 *     format  class  length  pointers
 *     POINTERS  length oops
 *     WORDS     length 16-bit words, padded to 4 bytes
 *     BYTES     length bytes, padded to 4 bytes
 *     METHOD    `pointers` oops, then length bytes, padded to 4 bytes
 *
 * tools/stc.py writes the first image; M6 will write snapshots the same way.
 */
#include "interp.h"

static const uint8_t *p, *end;

static int need(uint32_t n) { return (uint32_t)(end - p) >= n; }

static uint32_t u32(void)
{
    uint32_t v = (uint32_t)p[0] | (uint32_t)p[1] << 8 | (uint32_t)p[2] << 16 | (uint32_t)p[3] << 24;
    p += 4;
    return v;
}

static int fail(const char *why)
{
    static const char prefix[] = "image: ";
    host_write(prefix, sizeof prefix - 1);
    uint32_t n = 0;
    while (why[n]) n++;
    host_write(why, n);
    host_write("\n", 1);
    return 0;
}

static uint32_t pad4(uint32_t n) { return (n + 3) & ~3u; }

int image_load(const uint8_t *data, uint32_t size, uint32_t heap_words, uint32_t max_objects)
{
    p = data;
    end = data + size;
    image_fingerprint = image_fingerprint_of(data, size);
    if (!need(12) || p[0] != 'B' || p[1] != 'L' || p[2] != 'N' || p[3] != '0') return fail("not a Balloon image");
    p += 4;
    if (u32() != 1) return fail("unknown version");
    uint32_t count = u32();
    if (count < 4) return fail("too few objects");
    if (!om_init(heap_words, max_objects)) return fail("bad memory size");

    uint32_t saved_every = om_gc_every;
    om_gc_every = 0;          /* nothing is reachable until the loading is done */
    const uint8_t *body = p;

    /* first pass: make every object, so that all oops exist */
    for (uint32_t k = 0; k < count; k++) {
        if (!need(16)) return fail("truncated");
        uint32_t format = u32(), class = u32(), length = u32(), pointers = u32();
        uint32_t bytes;
        switch (format) {
        case FMT_POINTERS: bytes = length * 4; break;
        case FMT_WORDS:    bytes = pad4(length * 2); break;
        case FMT_BYTES:    bytes = pad4(length); break;
        case FMT_METHOD:   bytes = pointers * 4 + pad4(length); break;
        default: return fail("bad format");
        }
        if (!need(bytes)) return fail("truncated");
        p += bytes;
        oop_t o;
        if (k < 3) {
            o = (oop_t)(2 * (k + 1));
            if (format != FMT_POINTERS || length != 0) return fail("nil, false and true must be empty");
        } else {
            o = format == FMT_METHOD ? om_alloc_method(class, pointers, length) : om_alloc(class, (int)format, length);
            if (!o) { om_gc_every = saved_every; return fail("the image does not fit"); }
            if (o != (oop_t)(2 * (k + 1))) { om_gc_every = saved_every; return fail("objects out of order"); }
        }
        om_set_class(o, class);
    }

    /* second pass: the contents */
    p = body;
    for (uint32_t k = 0; k < count; k++) {
        oop_t o = (oop_t)(2 * (k + 1));
        uint32_t format = u32();
        (void)u32();
        uint32_t length = u32(), pointers = u32();
        if (format == FMT_POINTERS || format == FMT_METHOD) {
            uint32_t n = format == FMT_POINTERS ? length : pointers;
            for (uint32_t i = 0; i < n; i++) om_store(o, i, u32());
        }
        if (format == FMT_WORDS) {
            for (uint32_t i = 0; i < length; i++) om_store_word(o, i, (uint16_t)(p[2 * i] | p[2 * i + 1] << 8));
            p += pad4(length * 2);
        }
        if (format == FMT_BYTES || format == FMT_METHOD) {
            for (uint32_t i = 0; i < length; i++) om_store_byte(o, i, p[i]);
            p += pad4(length);
        }
    }
    om_gc_every = saved_every;
    if (p != end) return fail("trailing bytes");
    if (!om_verify()) return fail("inconsistent");
    if (om_pointer_count(SPECIAL_OBJECTS) < SO_COUNT) return fail("too few special objects");
    return 1;
}
