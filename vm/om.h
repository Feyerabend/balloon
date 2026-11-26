/* om.h — the object memory, after the Blue Book (chapter 30), with
 * 32-bit pointers and a mark-compact collector.
 *
 * An object pointer (oop_t) is either a SmallInteger, with the low bit 1 and
 * a 31-bit value above it, or an even number 2i naming entry i of the object
 * table. The entry says where the object lies in the heap and what kind it
 * is; nothing else in the system knows an object's address. So:
 *
 *   - the collector may slide objects about and only updates the table;
 *   - become: swaps two entries, and every reference changes with them;
 *   - a snapshot is the table and the heap, copied as they are.
 *
 * In the heap an object is three header words, then its body:
 *
 *   [ size in heap words, header included ] [ class ] [ its own oop ] body...
 *
 * The third word leads back from the heap to the table, for compaction.
 *
 * An object's body is one of four formats, as in the book:
 *   POINTERS  32-bit fields holding oops            (Array, classes, contexts)
 *   WORDS     16-bit words                          (Bitmap, LargeInteger digits)
 *   BYTES     bytes                                 (String, Symbol, ByteArray)
 *   METHOD    pointer fields, then bytes            (CompiledMethod: header and
 *                                                    literals, then bytecodes)
 */
#ifndef OM_H
#define OM_H

#include <stdint.h>

typedef uint32_t oop_t;

enum { FMT_POINTERS = 0, FMT_WORDS = 1, FMT_BYTES = 2, FMT_METHOD = 3 };

/* The book's well-known pointers (chapter 27): the first three entries. */
#define NIL_OOP   ((oop_t)2)
#define FALSE_OOP ((oop_t)4)
#define TRUE_OOP  ((oop_t)6)

/* SmallIntegers: 31 bits, -2^30 .. 2^30 - 1 */
#define SMALLINT_MIN (-(1 << 30))
#define SMALLINT_MAX ((1 << 30) - 1)

static inline int     om_is_int(oop_t p)    { return p & 1; }
static inline int32_t om_int_value(oop_t p) { return (int32_t)p >> 1; }
static inline oop_t   om_int(int32_t v)     { return ((uint32_t)v << 1) | 1; }
static inline int     om_int_fits(int64_t v){ return v >= SMALLINT_MIN && v <= SMALLINT_MAX; }

/* The largest heap and table the static arrays hold; om_init() may ask for
 * less (the tests use small ones, to collect often). */
#define OM_MAX_HEAP_WORDS (8u << 20)   /* 32 MiB */
#define OM_MAX_OBJECTS    (1u << 20)

/* Start an empty memory holding nil, false and true (whose classes are nil
 * until the image is built). Returns 0 if the sizes are out of range. */
int   om_init(uint32_t heap_words, uint32_t max_objects);

/* A new object of `class`, with `length` fields (POINTERS), 16-bit words
 * (WORDS) or bytes (BYTES). Pointer fields start as nil, the rest as 0.
 * May collect garbage, so any oop held in a C variable must be a root.
 * Returns 0 when memory is full even after a collection. */
oop_t om_alloc(oop_t class, int format, uint32_t length);
/* A METHOD object: `pointers` pointer fields, then `bytes` bytes. */
oop_t om_alloc_method(oop_t class, uint32_t pointers, uint32_t bytes);

/* Roots: C variables holding oops, which the collector reads and keeps.
 * Pushed and popped in LIFO order, like a shadow stack. */
void  om_push_root(oop_t *p);
void  om_pop_roots(int n);

int      om_is_object(oop_t p);           /* a live object, not an int or a free entry */
int      om_format(oop_t p);
oop_t    om_class(oop_t p);               /* nil for SmallIntegers, until M2 */
void     om_set_class(oop_t p, oop_t class);
uint32_t om_pointer_count(oop_t p);       /* fields that hold oops */
uint32_t om_word_count(oop_t p);          /* WORDS: 16-bit words */
uint32_t om_byte_count(oop_t p);          /* BYTES and METHOD: bytes after the pointers */

oop_t    om_fetch(oop_t p, uint32_t i);
void     om_store(oop_t p, uint32_t i, oop_t v);
uint16_t om_fetch_word(oop_t p, uint32_t i);
void     om_store_word(oop_t p, uint32_t i, uint16_t v);
uint8_t  om_fetch_byte(oop_t p, uint32_t i);
void     om_store_byte(oop_t p, uint32_t i, uint8_t v);
uint16_t *om_words(oop_t p);              /* the body of a WORDS object, e.g. for BitBlt */
uint8_t  *om_bytes(oop_t p);              /* the bytes of a BYTES object, e.g. a String */

/* Swap the identities of two objects: every reference to a now refers to
 * b's contents, and the other way round. */
void  om_become(oop_t a, oop_t b);

/* Collect now. Returns the number of objects freed. */
uint32_t om_collect(void);

/* Check every table entry, every heap header and every pointer field.
 * Returns 1 if the memory is consistent; otherwise prints why (natively)
 * and returns 0. */
int   om_verify(void);

/* Snapshots (see vm/snapshot.c): the memory's own state, and where its
 * table and heap are, to be written out as they are and read back in. */
typedef struct {
    uint32_t heap_limit, table_limit, heap_top, fresh, free_head, live;
} om_state_t;
om_state_t om_state(void);
void     *om_table_bytes(void);       /* fresh entries of 8 bytes */
uint32_t *om_heap_words(void);        /* heap_top words */
uint32_t  om_table_capacity(void);    /* in bytes */
uint32_t  om_heap_capacity(void);     /* in bytes */
/* Take a state whose table and heap have been copied into place; check it
 * all (om_verify). Returns 0 if it is not a consistent memory. */
int       om_restore(const om_state_t *s);

typedef struct {
    uint32_t heap_words, heap_used;
    uint32_t objects, max_objects;
    uint32_t collections, freed, moved_words;
} om_stats_t;
om_stats_t om_stats(void);

/* Testing: collect before every n-th allocation (0: only when full), and
 * verify the memory before and after each collection. */
extern uint32_t om_gc_every;
extern int      om_gc_verify;
/* Testing: a smaller mark stack, to exercise the rescan after an overflow. */
extern uint32_t om_mark_stack;

#endif
