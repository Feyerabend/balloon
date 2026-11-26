/* om.c — the object memory: the object table, the heap, and the collector.
 *
 * The collector is mark-compact. Marking starts from nil, false, true and the
 * roots, follows each object's class and pointer fields with an explicit
 * stack (rescanning the marked objects if the stack overflows), and sets a
 * bit in each live object's table entry. Compaction then walks the heap from
 * the bottom, sliding each live object down over the dead ones and writing
 * its new address into its table entry; a dead object's entry goes to the
 * free list. No pointer anywhere is changed, because no pointer is an
 * address. (The Blue Book counts references instead, and sweeps for cycles.)
 */
#include "om.h"

#ifndef __wasm__
#include <stdio.h>
#include <stdlib.h>
#define REPORT(...) fprintf(stderr, __VA_ARGS__)
#define CHECK(cond, ...) do { if (!(cond)) { fprintf(stderr, "object memory: " __VA_ARGS__); fputc('\n', stderr); abort(); } } while (0)
#else
#define REPORT(...) ((void)0)
#define CHECK(cond, ...) do { if (!(cond)) __builtin_trap(); } while (0)
#endif

#define HEADER     3          /* size, class, own oop */
#define F_FORMAT   0x03u
#define F_PAD_SHIFT 2         /* unused 16-bit words or bytes at the end: 0..3 */
#define F_PAD      0x0Cu
#define F_FREE     0x10u
#define F_MARK     0x20u
#define F_PTRS_SHIFT 8        /* METHOD: the number of pointer fields */

typedef struct {
    uint32_t addr;    /* heap word index of the header; next free entry if free */
    uint32_t flags;
} entry_t;

static uint32_t heap[OM_MAX_HEAP_WORDS];
static entry_t  table[OM_MAX_OBJECTS];
static uint32_t heap_limit, heap_top;
static uint32_t table_limit;
static uint32_t fresh;        /* entries from here on have never been used */
static uint32_t free_head;    /* 0: no free entry */
static uint32_t live;

static oop_t   *roots[1024];
static int      nroots;

static uint32_t alloc_count;
static om_stats_t stats;

uint32_t om_gc_every;
int      om_gc_verify;

/* ---- the table -------------------------------------------------------- */

static inline uint32_t idx(oop_t p) { return p >> 1; }

static inline entry_t *entry(oop_t p)
{
    CHECK(!om_is_int(p) && p != 0 && idx(p) < fresh && !(table[idx(p)].flags & F_FREE),
          "%u is not an object", (unsigned)p);
    return &table[idx(p)];
}

int om_is_object(oop_t p)
{
    return !om_is_int(p) && p != 0 && idx(p) < fresh && !(table[idx(p)].flags & F_FREE);
}

static inline uint32_t *body(oop_t p) { return heap + entry(p)->addr + HEADER; }
static inline uint32_t body_words(const entry_t *e) { return heap[e->addr] - HEADER; }

static uint32_t pointer_fields(const entry_t *e)
{
    switch (e->flags & F_FORMAT) {
    case FMT_POINTERS: return body_words(e);
    case FMT_METHOD:   return e->flags >> F_PTRS_SHIFT;
    default:           return 0;
    }
}

/* ---- roots -------------------------------------------------------------- */

void om_push_root(oop_t *p)
{
    CHECK(nroots < (int)(sizeof roots / sizeof roots[0]), "too many roots");
    roots[nroots++] = p;
}

void om_pop_roots(int n)
{
    CHECK(n <= nroots, "popping %d roots of %d", n, nroots);
    nroots -= n;
}

/* ---- collection ----------------------------------------------------------- */

#define MARK_STACK 65536
static uint32_t mark_stack[MARK_STACK];
static int      mark_sp, mark_overflow;
uint32_t        om_mark_stack = MARK_STACK;

static void mark(oop_t p)
{
    /* not only SmallIntegers: while om_init() makes nil, false and true,
     * a collection may come before they exist */
    if (!om_is_object(p)) return;
    entry_t *e = &table[idx(p)];
    if (e->flags & F_MARK) return;
    e->flags |= F_MARK;
    if (mark_sp < (int)om_mark_stack && mark_sp < MARK_STACK) mark_stack[mark_sp++] = idx(p);
    else mark_overflow = 1;
}

static void scan(uint32_t i)
{
    entry_t *e = &table[i];
    mark(heap[e->addr + 1]);
    uint32_t n = pointer_fields(e);
    const uint32_t *b = heap + e->addr + HEADER;
    for (uint32_t k = 0; k < n; k++) mark(b[k]);
}

static void mark_all(void)
{
    mark(NIL_OOP); mark(FALSE_OOP); mark(TRUE_OOP);
    for (int r = 0; r < nroots; r++) mark(*roots[r]);
    do {
        while (mark_sp > 0) scan(mark_stack[--mark_sp]);
        if (!mark_overflow) break;
        /* the stack overflowed: some marked objects were never scanned;
         * scanning every marked object again finds their children */
        mark_overflow = 0;
        for (uint32_t i = 1; i < fresh; i++)
            if ((table[i].flags & (F_MARK | F_FREE)) == F_MARK) scan(i);
    } while (mark_sp > 0 || mark_overflow);
}

static uint32_t compact(void)
{
    uint32_t src = 0, dst = 0, freed = 0;
    while (src < heap_top) {
        uint32_t size = heap[src];
        uint32_t i = idx(heap[src + 2]);
        entry_t *e = &table[i];
        if (e->flags & F_MARK) {
            if (dst != src) {
                for (uint32_t k = 0; k < size; k++) heap[dst + k] = heap[src + k];
                stats.moved_words += size;
            }
            e->addr = dst;
            e->flags &= ~F_MARK;
            dst += size;
        } else {
            e->flags = F_FREE;
            e->addr = free_head;
            free_head = i;
            freed++;
        }
        src += size;
    }
    heap_top = dst;
    live -= freed;
    return freed;
}

uint32_t om_collect(void)
{
    if (om_gc_verify) CHECK(om_verify(), "inconsistent before a collection");
    mark_all();
    uint32_t freed = compact();
    stats.collections++;
    stats.freed += freed;
    if (om_gc_verify) CHECK(om_verify(), "inconsistent after a collection");
    return freed;
}

/* ---- allocation ----------------------------------------------------------- */

static int has_entry(void) { return free_head != 0 || fresh < table_limit; }

static uint32_t take_entry(void)
{
    if (free_head) {
        uint32_t i = free_head;
        free_head = table[i].addr;
        return i;
    }
    return fresh++;
}

static oop_t allocate(oop_t class, uint32_t flags, uint32_t words)
{
    if (words > OM_MAX_HEAP_WORDS - HEADER) return 0;
    uint32_t size = HEADER + words;

    om_push_root(&class);
    if (om_gc_every && ++alloc_count % om_gc_every == 0) om_collect();
    if (heap_top + size > heap_limit || !has_entry()) om_collect();
    om_pop_roots(1);
    if (heap_top + size > heap_limit || !has_entry()) return 0;

    uint32_t i = take_entry();
    oop_t p = (oop_t)i << 1;
    table[i].addr = heap_top;
    table[i].flags = flags;
    uint32_t *h = heap + heap_top;
    h[0] = size;
    h[1] = class;
    h[2] = p;
    uint32_t fill = (flags & F_FORMAT) == FMT_POINTERS ? NIL_OOP : 0;
    uint32_t nptr = (flags & F_FORMAT) == FMT_METHOD ? flags >> F_PTRS_SHIFT : 0;
    for (uint32_t k = 0; k < words; k++) h[HEADER + k] = k < nptr ? NIL_OOP : fill;
    heap_top += size;
    live++;
    return p;
}

oop_t om_alloc(oop_t class, int format, uint32_t length)
{
    switch (format) {
    case FMT_POINTERS:
        return allocate(class, FMT_POINTERS, length);
    case FMT_WORDS: {
        uint32_t w = (length + 1) / 2;
        return allocate(class, FMT_WORDS | ((w * 2 - length) << F_PAD_SHIFT), w);
    }
    case FMT_BYTES: {
        uint32_t w = (length + 3) / 4;
        return allocate(class, FMT_BYTES | ((w * 4 - length) << F_PAD_SHIFT), w);
    }
    default:
        return 0;
    }
}

oop_t om_alloc_method(oop_t class, uint32_t pointers, uint32_t bytes)
{
    if (pointers >= (1u << 24)) return 0;
    uint32_t w = (bytes + 3) / 4;
    return allocate(class, FMT_METHOD | ((w * 4 - bytes) << F_PAD_SHIFT) | (pointers << F_PTRS_SHIFT),
                    pointers + w);
}

/* ---- access --------------------------------------------------------------- */

int om_format(oop_t p) { return (int)(entry(p)->flags & F_FORMAT); }

oop_t om_class(oop_t p)
{
    if (om_is_int(p)) return NIL_OOP;
    return heap[entry(p)->addr + 1];
}

void om_set_class(oop_t p, oop_t class) { heap[entry(p)->addr + 1] = class; }

uint32_t om_pointer_count(oop_t p) { return pointer_fields(entry(p)); }

uint32_t om_word_count(oop_t p)
{
    const entry_t *e = entry(p);
    if ((e->flags & F_FORMAT) != FMT_WORDS) return 0;
    return body_words(e) * 2 - ((e->flags & F_PAD) >> F_PAD_SHIFT);
}

uint32_t om_byte_count(oop_t p)
{
    const entry_t *e = entry(p);
    uint32_t f = e->flags & F_FORMAT;
    if (f != FMT_BYTES && f != FMT_METHOD) return 0;
    return (body_words(e) - pointer_fields(e)) * 4 - ((e->flags & F_PAD) >> F_PAD_SHIFT);
}

oop_t om_fetch(oop_t p, uint32_t i)
{
    CHECK(i < om_pointer_count(p), "field %u of %u", (unsigned)i, (unsigned)om_pointer_count(p));
    return body(p)[i];
}

void om_store(oop_t p, uint32_t i, oop_t v)
{
    CHECK(i < om_pointer_count(p), "field %u of %u", (unsigned)i, (unsigned)om_pointer_count(p));
    body(p)[i] = v;
}

uint16_t *om_words(oop_t p) { return (uint16_t *)body(p); }

uint16_t om_fetch_word(oop_t p, uint32_t i)
{
    CHECK(i < om_word_count(p), "word %u of %u", (unsigned)i, (unsigned)om_word_count(p));
    return om_words(p)[i];
}

void om_store_word(oop_t p, uint32_t i, uint16_t v)
{
    CHECK(i < om_word_count(p), "word %u of %u", (unsigned)i, (unsigned)om_word_count(p));
    om_words(p)[i] = v;
}

static uint8_t *bytes(oop_t p) { return (uint8_t *)(body(p) + om_pointer_count(p)); }
uint8_t *om_bytes(oop_t p) { return bytes(p); }

uint8_t om_fetch_byte(oop_t p, uint32_t i)
{
    CHECK(i < om_byte_count(p), "byte %u of %u", (unsigned)i, (unsigned)om_byte_count(p));
    return bytes(p)[i];
}

void om_store_byte(oop_t p, uint32_t i, uint8_t v)
{
    CHECK(i < om_byte_count(p), "byte %u of %u", (unsigned)i, (unsigned)om_byte_count(p));
    bytes(p)[i] = v;
}

void om_become(oop_t a, oop_t b)
{
    entry_t *ea = entry(a), *eb = entry(b);
    entry_t t = *ea;
    *ea = *eb;
    *eb = t;
    heap[ea->addr + 2] = a;
    heap[eb->addr + 2] = b;
}

/* ---- set-up, statistics, verification ---------------------------------------- */

int om_init(uint32_t heap_words, uint32_t max_objects)
{
    if (heap_words < 64 || heap_words > OM_MAX_HEAP_WORDS) return 0;
    if (max_objects < 8 || max_objects > OM_MAX_OBJECTS) return 0;
    heap_limit = heap_words;
    table_limit = max_objects;
    heap_top = 0;
    fresh = 1;              /* entry 0 is never used: oop 0 means "none" */
    free_head = 0;
    live = 0;
    nroots = 0;
    alloc_count = 0;
    stats = (om_stats_t){ 0 };
    /* nil, false and true are the first three entries: oops 2, 4 and 6 */
    oop_t n = om_alloc(NIL_OOP, FMT_POINTERS, 0);
    oop_t f = om_alloc(NIL_OOP, FMT_POINTERS, 0);
    oop_t t = om_alloc(NIL_OOP, FMT_POINTERS, 0);
    return n == NIL_OOP && f == FALSE_OOP && t == TRUE_OOP;
}

om_stats_t om_stats(void)
{
    om_stats_t s = stats;
    s.heap_words = heap_limit;
    s.heap_used = heap_top;
    s.objects = live;
    s.max_objects = table_limit;
    return s;
}

static int valid_ref(oop_t p)
{
    return om_is_int(p) || om_is_object(p);
}

#define BAD(...) do { REPORT("verify: " __VA_ARGS__); REPORT("\n"); return 0; } while (0)

int om_verify(void)
{
    uint32_t used = 0, freecount = 0;
    for (uint32_t i = 1; i < fresh; i++) {
        const entry_t *e = &table[i];
        if (e->flags & F_FREE) { freecount++; continue; }
        used++;
        if (e->flags & F_MARK) BAD("entry %u is still marked", (unsigned)i);
        if (e->addr + HEADER > heap_top) BAD("entry %u lies outside the heap", (unsigned)i);
        uint32_t size = heap[e->addr];
        if (size < HEADER || e->addr + size > heap_top) BAD("entry %u has size %u", (unsigned)i, (unsigned)size);
        if (heap[e->addr + 2] != i << 1) BAD("entry %u's object points back to %u", (unsigned)i, (unsigned)heap[e->addr + 2]);
        if (pointer_fields(e) > size - HEADER) BAD("entry %u has more pointer fields than words", (unsigned)i);
        uint32_t pad = (e->flags & F_PAD) >> F_PAD_SHIFT, f = e->flags & F_FORMAT;
        if ((f == FMT_POINTERS && pad) || (f == FMT_WORDS && pad > 1)) BAD("entry %u has padding %u", (unsigned)i, (unsigned)pad);
        if (!valid_ref(heap[e->addr + 1])) BAD("entry %u has class %u", (unsigned)i, (unsigned)heap[e->addr + 1]);
        for (uint32_t k = 0; k < pointer_fields(e); k++)
            if (!valid_ref(heap[e->addr + HEADER + k]))
                BAD("entry %u, field %u: %u is not an object", (unsigned)i, (unsigned)k, (unsigned)heap[e->addr + HEADER + k]);
    }
    if (used != live) BAD("%u entries in use, %u expected", (unsigned)used, (unsigned)live);

    uint32_t n = 0;
    for (uint32_t i = free_head; i; i = table[i].addr) {
        if (i >= fresh || !(table[i].flags & F_FREE)) BAD("the free list holds entry %u", (unsigned)i);
        if (++n > freecount) BAD("the free list is longer than the free entries");
    }
    if (n != freecount) BAD("the free list holds %u of %u free entries", (unsigned)n, (unsigned)freecount);

    uint32_t a = 0, objects = 0;
    while (a < heap_top) {
        uint32_t size = heap[a];
        if (size < HEADER || a + size > heap_top) BAD("heap word %u: size %u", (unsigned)a, (unsigned)size);
        oop_t self = heap[a + 2];
        if (!om_is_object(self) || table[idx(self)].addr != a) BAD("heap word %u: the object is not its entry's", (unsigned)a);
        objects++;
        a += size;
    }
    if (objects != live) BAD("%u objects in the heap, %u entries", (unsigned)objects, (unsigned)live);
    return 1;
}

/* ---- snapshots ------------------------------------------------------------------ */

om_state_t om_state(void)
{
    om_state_t s = { heap_limit, table_limit, heap_top, fresh, free_head, live };
    return s;
}

void *om_table_bytes(void) { return table; }
uint32_t *om_heap_words(void) { return heap; }
uint32_t om_table_capacity(void) { return (uint32_t)sizeof table; }
uint32_t om_heap_capacity(void) { return (uint32_t)sizeof heap; }

int om_restore(const om_state_t *s)
{
    if (s->heap_limit < 64 || s->heap_limit > OM_MAX_HEAP_WORDS) return 0;
    if (s->table_limit < 8 || s->table_limit > OM_MAX_OBJECTS) return 0;
    if (s->heap_top > s->heap_limit || s->fresh > s->table_limit || s->fresh < 4) return 0;
    heap_limit = s->heap_limit;
    table_limit = s->table_limit;
    heap_top = s->heap_top;
    fresh = s->fresh;
    free_head = s->free_head;
    live = s->live;
    nroots = 0;
    alloc_count = 0;
    stats = (om_stats_t){ 0 };
    return om_verify();
}
