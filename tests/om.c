/* om.c — checks of the object memory.
 *
 *   ./build/omtest [--gc-every N] [--gc-verify] [--mark-stack N] [--heap WORDS] [--objects N] [--steps N]
 *
 * Fixed checks first (SmallIntegers, the well-known oops, each format, sizes,
 * running out of memory), then a random torture: a root Array of slots, into
 * which new objects of every format are stored, often referring to each
 * other, dropping the ones they replace; now and then two objects swap
 * identities with become:. A model on the C side remembers what every
 * object should hold, and the whole reachable graph is checked against it,
 * across thousands of collections.
 *
 * The model distinguishes an object's *identity* (which slot or field
 * refers to it; what become: swaps) from its *contents* (what was written
 * into it). Every object begins with its contents' number written into it.
 */
#include <stdio.h>
#include <stdlib.h>
#include <string.h>
#include "om.h"

static int failures;
#define EXPECT(cond, ...) do { if (!(cond)) { failures++; fprintf(stderr, "FAIL %s:%d: ", __FILE__, __LINE__); fprintf(stderr, __VA_ARGS__); fputc('\n', stderr); } } while (0)

/* ---- fixed checks ---------------------------------------------------- */

static void check_basics(uint32_t heap_words, uint32_t objects)
{
    EXPECT(om_init(heap_words, objects), "om_init");
    EXPECT(om_is_object(NIL_OOP) && om_is_object(FALSE_OOP) && om_is_object(TRUE_OOP), "nil, false, true");

    int32_t ints[] = { 0, 1, -1, 12345, -12345, SMALLINT_MAX, SMALLINT_MIN };
    for (unsigned i = 0; i < sizeof ints / sizeof ints[0]; i++) {
        oop_t p = om_int(ints[i]);
        EXPECT(om_is_int(p) && om_int_value(p) == ints[i], "SmallInteger %d", ints[i]);
    }
    EXPECT(om_int_fits(SMALLINT_MAX) && !om_int_fits((int64_t)SMALLINT_MAX + 1), "SmallInteger range, top");
    EXPECT(om_int_fits(SMALLINT_MIN) && !om_int_fits((int64_t)SMALLINT_MIN - 1), "SmallInteger range, bottom");

    oop_t a = om_alloc(NIL_OOP, FMT_POINTERS, 5);
    om_push_root(&a);
    EXPECT(om_pointer_count(a) == 5 && om_fetch(a, 4) == NIL_OOP, "a new Array holds nils");
    for (uint32_t n = 0; n <= 9; n++) {
        oop_t w = om_alloc(NIL_OOP, FMT_WORDS, n);
        EXPECT(om_word_count(w) == n && om_pointer_count(w) == 0, "%u words", (unsigned)n);
        for (uint32_t i = 0; i < n; i++) om_store_word(w, i, (uint16_t)(0xBEEF + i));
        for (uint32_t i = 0; i < n; i++) EXPECT(om_fetch_word(w, i) == (uint16_t)(0xBEEF + i), "word %u", (unsigned)i);
        oop_t b = om_alloc(NIL_OOP, FMT_BYTES, n);
        EXPECT(om_byte_count(b) == n, "%u bytes", (unsigned)n);
        for (uint32_t i = 0; i < n; i++) om_store_byte(b, i, (uint8_t)(200 + i));
        for (uint32_t i = 0; i < n; i++) EXPECT(om_fetch_byte(b, i) == (uint8_t)(200 + i), "byte %u", (unsigned)i);
        oop_t m = om_alloc_method(NIL_OOP, 3, n);
        EXPECT(om_pointer_count(m) == 3 && om_byte_count(m) == n && om_fetch(m, 2) == NIL_OOP, "method, %u bytes", (unsigned)n);
        for (uint32_t i = 0; i < n; i++) om_store_byte(m, i, (uint8_t)i);
        om_store(m, 0, om_int(7));
        EXPECT(om_fetch(m, 0) == om_int(7) && (n == 0 || om_fetch_byte(m, 0) == 0), "method fields and bytes apart");
    }

    /* become: swaps contents, keeps identities */
    oop_t x = om_alloc(NIL_OOP, FMT_POINTERS, 1), y;
    om_push_root(&x);
    y = om_alloc(NIL_OOP, FMT_BYTES, 3);
    om_push_root(&y);
    om_store(x, 0, om_int(42));
    om_store_byte(y, 2, 9);
    om_store(a, 0, x);
    om_become(x, y);
    EXPECT(om_format(x) == FMT_BYTES && om_fetch_byte(x, 2) == 9, "x has y's contents");
    EXPECT(om_format(y) == FMT_POINTERS && om_fetch(y, 0) == om_int(42), "y has x's contents");
    EXPECT(om_fetch(a, 0) == x && om_format(om_fetch(a, 0)) == FMT_BYTES, "a reference follows the identity");
    om_collect();
    EXPECT(om_verify() && om_fetch_byte(x, 2) == 9 && om_fetch(y, 0) == om_int(42), "after a collection");
    om_pop_roots(3);

    /* garbage is collected; a full memory says so and recovers */
    om_stats_t before = om_stats();
    om_collect();
    om_stats_t after = om_stats();
    EXPECT(after.objects == 3 && after.freed > before.freed, "only nil, false, true survive (%u)", (unsigned)after.objects);
    EXPECT(om_alloc(NIL_OOP, FMT_BYTES, heap_words * 4) == 0, "a too large object is refused");
    EXPECT(om_alloc(NIL_OOP, FMT_POINTERS, 10) != 0, "and memory is usable after");
    EXPECT(om_verify(), "verify at the end of the fixed checks");
}

/* ---- the torture ---------------------------------------------------------- */

#define SLOTS 256
#define MAX_PTRS 8

typedef struct {
    int format;
    uint32_t length;              /* fields, words or bytes after the pointers */
    uint32_t pointers;            /* METHOD: pointer fields */
    int32_t  child[MAX_PTRS];     /* per pointer field: identity + 1, or -(value + 1) for a SmallInteger... */
    int      is_ref[MAX_PTRS];
} contents_t;

static contents_t *contents;      /* by contents number */
static uint32_t   *content_of;    /* identity -> contents number */
static uint32_t   *seen;          /* identity -> stamp of the last check that visited it */
static uint32_t    stamp;
static uint32_t    slot_ident[SLOTS];
static uint32_t    next_ident;

static uint8_t  byte_at(uint32_t c, uint32_t i) { return (uint8_t)(c * 31 + i * 7); }
static uint16_t word_at(uint32_t c, uint32_t i) { return (uint16_t)(c * 2654435761u + i * 40503u); }

/* the contents number, as written into the first field, words or bytes */
static uint32_t read_number(oop_t p, const contents_t *c)
{
    switch (c->format) {
    case FMT_POINTERS: case FMT_METHOD: return (uint32_t)om_int_value(om_fetch(p, 0));
    case FMT_WORDS:  return (uint32_t)om_fetch_word(p, 0) | (uint32_t)om_fetch_word(p, 1) << 16;
    default: {
        uint32_t n = 0;
        for (int i = 0; i < 4; i++) n |= (uint32_t)om_fetch_byte(p, i) << (8 * i);
        return n;
    }
    }
}

static int check_object(oop_t p, uint32_t ident, int depth);

static int check_object(oop_t p, uint32_t ident, int depth)
{
    if (!om_is_object(p)) { fprintf(stderr, "identity %u: %u is not an object\n", ident, p); return 0; }
    if (seen[ident] == stamp) return 1;
    seen[ident] = stamp;
    uint32_t cn = content_of[ident];
    const contents_t *c = &contents[cn];
    if (om_format(p) != c->format) { fprintf(stderr, "identity %u: format %d, expected %d\n", ident, om_format(p), c->format); return 0; }
    if (read_number(p, c) != cn) { fprintf(stderr, "identity %u: contents %u, expected %u\n", ident, read_number(p, c), cn); return 0; }
    switch (c->format) {
    case FMT_WORDS:
        if (om_word_count(p) != c->length) return 0;
        for (uint32_t i = 2; i < c->length; i++) if (om_fetch_word(p, i) != word_at(cn, i)) return 0;
        return 1;
    case FMT_BYTES:
        if (om_byte_count(p) != c->length) return 0;
        for (uint32_t i = 4; i < c->length; i++) if (om_fetch_byte(p, i) != byte_at(cn, i)) return 0;
        return 1;
    case FMT_METHOD:
        if (om_byte_count(p) != c->length) return 0;
        for (uint32_t i = 0; i < c->length; i++) if (om_fetch_byte(p, i) != byte_at(cn, i)) return 0;
        break;
    }
    if (om_pointer_count(p) != c->pointers) return 0;
    for (uint32_t k = 1; k < c->pointers; k++) {
        oop_t f = om_fetch(p, k);
        if (!c->is_ref[k]) {
            if (f != om_int(c->child[k])) { fprintf(stderr, "identity %u field %u: wrong SmallInteger\n", ident, k); return 0; }
        } else if (depth < 10000 && !check_object(f, (uint32_t)c->child[k], depth + 1)) {
            return 0;
        }
    }
    return 1;
}

static int check_all(oop_t root)
{
    stamp++;
    for (int s = 0; s < SLOTS; s++) {
        oop_t p = om_fetch(root, s);
        if (slot_ident[s] == 0) { if (p != NIL_OOP) return 0; continue; }
        if (!check_object(p, slot_ident[s] - 1, 0)) { fprintf(stderr, "slot %d\n", s); return 0; }
    }
    return 1;
}

static int torture(uint32_t steps)
{
    contents = calloc(steps + 1, sizeof *contents);
    content_of = calloc(steps + 1, sizeof *content_of);
    seen = calloc(steps + 1, sizeof *seen);
    memset(slot_ident, 0, sizeof slot_ident);
    next_ident = 0;

    oop_t root = om_alloc(NIL_OOP, FMT_POINTERS, SLOTS);
    if (!root) { fprintf(stderr, "no room for the root\n"); return 0; }
    om_push_root(&root);
    /* identities of objects held only by C variables during a step */
    oop_t fresh = NIL_OOP;
    om_push_root(&fresh);

    uint32_t full = 0;
    for (uint32_t step = 0; step < steps; step++) {
        int action = rand() % 20;
        if (action == 0) {
            /* become: two slots' objects swap identities */
            int a = rand() % SLOTS, b = rand() % SLOTS;
            if (a != b && slot_ident[a] && slot_ident[b]) {
                om_become(om_fetch(root, a), om_fetch(root, b));
                uint32_t ia = slot_ident[a] - 1, ib = slot_ident[b] - 1;
                uint32_t t = content_of[ia];
                content_of[ia] = content_of[ib];
                content_of[ib] = t;
            }
            continue;
        }
        if (action == 1) {
            int s = rand() % SLOTS;
            om_store(root, s, NIL_OOP);
            slot_ident[s] = 0;
            continue;
        }

        uint32_t id = next_ident++;
        contents_t *c = &contents[id];
        int pick = rand() % 4;
        c->format = pick == 0 ? FMT_POINTERS : pick == 1 ? FMT_WORDS : pick == 2 ? FMT_BYTES : FMT_METHOD;
        switch (c->format) {
        case FMT_POINTERS:
            c->pointers = 1 + rand() % MAX_PTRS;
            c->length = c->pointers;
            fresh = om_alloc(NIL_OOP, FMT_POINTERS, c->pointers);
            break;
        case FMT_WORDS:
            c->length = 2 + rand() % 40;
            fresh = om_alloc(NIL_OOP, FMT_WORDS, c->length);
            break;
        case FMT_BYTES:
            c->length = 4 + rand() % 60;
            fresh = om_alloc(NIL_OOP, FMT_BYTES, c->length);
            break;
        default:
            c->pointers = 1 + rand() % 4;
            c->length = rand() % 30;
            fresh = om_alloc_method(NIL_OOP, c->pointers, c->length);
        }
        if (!fresh) {
            /* full: forget a few slots, and go on */
            full++;
            next_ident--;
            for (int k = 0; k < 8; k++) { int s = rand() % SLOTS; om_store(root, s, NIL_OOP); slot_ident[s] = 0; }
            fresh = NIL_OOP;
            continue;
        }
        content_of[id] = id;

        switch (c->format) {
        case FMT_WORDS:
            om_store_word(fresh, 0, (uint16_t)id);
            om_store_word(fresh, 1, (uint16_t)(id >> 16));
            for (uint32_t i = 2; i < c->length; i++) om_store_word(fresh, i, word_at(id, i));
            break;
        case FMT_BYTES:
            for (int i = 0; i < 4; i++) om_store_byte(fresh, i, (uint8_t)(id >> (8 * i)));
            for (uint32_t i = 4; i < c->length; i++) om_store_byte(fresh, i, byte_at(id, i));
            break;
        case FMT_METHOD:
            for (uint32_t i = 0; i < c->length; i++) om_store_byte(fresh, i, byte_at(id, i));
            break;
        }
        if (c->format == FMT_POINTERS || c->format == FMT_METHOD) {
            om_store(fresh, 0, om_int((int32_t)id));
            for (uint32_t k = 1; k < c->pointers; k++) {
                int s = rand() % SLOTS;
                if (rand() % 3 && slot_ident[s]) {
                    c->is_ref[k] = 1;
                    c->child[k] = (int32_t)(slot_ident[s] - 1);
                    om_store(fresh, k, om_fetch(root, s));
                } else {
                    c->is_ref[k] = 0;
                    c->child[k] = rand() % 100000 - 50000;
                    om_store(fresh, k, om_int(c->child[k]));
                }
            }
        }
        int s = rand() % SLOTS;
        om_store(root, s, fresh);
        slot_ident[s] = id + 1;
        fresh = NIL_OOP;

        if (step % 997 == 0 && !check_all(root)) { fprintf(stderr, "FAIL: the graph is wrong at step %u\n", step); return 0; }
    }
    om_collect();
    int ok = check_all(root) && om_verify();
    om_pop_roots(2);
    om_stats_t st = om_stats();
    printf("ok: %u steps, %u collections, %u objects freed, %u words moved, %u times full; %u objects live\n",
           steps, st.collections, st.freed, st.moved_words, full, st.objects);
    free(contents); free(content_of); free(seen);
    return ok;
}

int main(int argc, char **argv)
{
    uint32_t heap = 1u << 16, objects = 1u << 12, steps = 200000;
    for (int i = 1; i < argc; i++) {
        if (!strcmp(argv[i], "--gc-every") && i + 1 < argc) om_gc_every = (uint32_t)atoi(argv[++i]);
        else if (!strcmp(argv[i], "--gc-verify")) om_gc_verify = 1;
        else if (!strcmp(argv[i], "--mark-stack") && i + 1 < argc) om_mark_stack = (uint32_t)atoi(argv[++i]);
        else if (!strcmp(argv[i], "--heap") && i + 1 < argc) heap = (uint32_t)atoi(argv[++i]);
        else if (!strcmp(argv[i], "--objects") && i + 1 < argc) objects = (uint32_t)atoi(argv[++i]);
        else if (!strcmp(argv[i], "--steps") && i + 1 < argc) steps = (uint32_t)atoi(argv[++i]);
        else { fprintf(stderr, "usage: %s [--gc-every N] [--gc-verify] [--mark-stack N] [--heap WORDS] [--objects N] [--steps N]\n", argv[0]); return 2; }
    }
    srand(1983);
    check_basics(heap, objects);
    if (failures) { fprintf(stderr, "FAIL: %d fixed checks\n", failures); return 1; }
    printf("ok: the fixed checks (SmallIntegers, nil/false/true, formats, become:, a full memory)\n");

    om_init(heap, objects);
    if (!torture(steps)) return 1;
    return 0;
}
