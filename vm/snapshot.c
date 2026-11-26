/* snapshot.c — saving the whole machine, and resuming it.
 *
 * A snapshot is a header, then the object table, then the heap, as the
 * object memory holds them: pointers are table indices, never addresses,
 * so nothing needs relocating. It is taken right after a compacting
 * collection, by primitive 97 (Smalltalk snapshot), with the active
 * context's stack answering true: resumed, the machine goes on from there.
 *
 *   magic "BLNS"  version  fingerprint  checksum
 *   the object memory's state (om_state_t)
 *   the active context  the start context
 *   table: fresh entries of 8 bytes      heap: heap_top words
 *
 * The fingerprint is that of the image the machine started from (and of
 * the VM's sizes): a snapshot of another image, or from another build, is
 * not resumed. The checksum covers the table and the heap.
 */
#include "interp.h"

#define SNAP_MAGIC   0x534E4C42u   /* "BLNS", little-endian */
#define SNAP_VERSION 1

uint32_t image_fingerprint;
static snap_header_t header;

static uint32_t fnv(uint32_t h, const uint8_t *p, uint32_t n)
{
    for (uint32_t i = 0; i < n; i++) { h ^= p[i]; h *= 16777619u; }
    return h;
}

uint32_t image_fingerprint_of(const uint8_t *image, uint32_t size)
{
    uint32_t sizes[4] = { OM_MAX_HEAP_WORDS, OM_MAX_OBJECTS, SO_COUNT, SNAP_VERSION };
    uint32_t h = fnv(2166136261u, image, size);
    return fnv(h, (const uint8_t *)sizes, sizeof sizes);
}

static uint32_t checksum(const om_state_t *s)
{
    uint32_t h = fnv(2166136261u, (const uint8_t *)om_table_bytes(), s->fresh * 8);
    return fnv(h, (const uint8_t *)om_heap_words(), s->heap_top * 4);
}

snap_header_t *snapshot_header(void) { return &header; }

int snapshot_write(oop_t active, oop_t start)
{
    header.magic = SNAP_MAGIC;
    header.version = SNAP_VERSION;
    header.fingerprint = image_fingerprint;
    header.om = om_state();
    header.checksum = checksum(&header.om);
    header.active = active;
    header.start = start;
    return host_snapshot(&header, sizeof header,
                         om_table_bytes(), header.om.fresh * 8,
                         om_heap_words(), header.om.heap_top * 4);
}

static int refuse(const char *why)
{
    static const char prefix[] = "snapshot: ";
    host_write(prefix, sizeof prefix - 1);
    uint32_t n = 0;
    while (why[n]) n++;
    host_write(why, n);
    host_write("; starting from the image instead\n", 34);
    return 0;
}

int snapshot_check_header(uint32_t table_bytes, uint32_t heap_bytes)
{
    if (header.magic != SNAP_MAGIC) return refuse("not a snapshot");
    if (header.version != SNAP_VERSION) return refuse("from another version");
    if (header.fingerprint != image_fingerprint) return refuse("of another image, or from another build");
    if (header.om.fresh * 8 != table_bytes || header.om.heap_top * 4 != heap_bytes) return refuse("truncated");
    if (table_bytes > om_table_capacity() || heap_bytes > om_heap_capacity()) return refuse("too large");
    return 1;
}

int snapshot_restore(void)
{
    if (checksum(&header.om) != header.checksum) return refuse("damaged");
    if (!om_restore(&header.om)) return refuse("inconsistent");
    if (!om_is_object(header.active) || !om_is_object(header.start)) return refuse("inconsistent");
    return interp_resume(header.active, header.start);
}
