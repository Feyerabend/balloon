/* interp.c — the bytecode interpreter, after the Blue Book (chapters 28, 29).
 *
 * The registers are the book's: the active context, its home context, the
 * method, the receiver, the instruction pointer and the stack pointer. They
 * hold oops, which never go stale when the collector moves objects, so they
 * are only kept alive (as roots), never refreshed. ip and sp are written
 * back into the context whenever another context becomes active, or the
 * active one is pushed as thisContext.
 *
 * Contexts are objects, allocated for every send and every block, as in
 * the book; blocks are BlockContexts sharing their home's temporaries
 * (Smalltalk-80 blocks are not closures, and are not re-entrant).
 *
 * The bytecodes:
 *   0–15    push receiver variable        112–119 push self true false nil -1 0 1 2
 *   16–31   push temporary                120–123 return self true false nil
 *   32–63   push literal constant         124 return top (from the home's sender)
 *   64–95   push literal variable         125 return top from block
 *   96–103  pop into receiver variable    128–130 extended push, store, pop and store
 *   104–111 pop into temporary            131–134 extended sends, and to super
 *   135 pop   136 dup   137 push thisContext
 *   144–151 short jump  152–159 short jump if false
 *   160–167 long jump   168–171 long jump if true   172–175 long jump if false
 *   176–191 arithmetic special selectors  192–207 other special selectors
 *   208–255 send literal selector, with 0, 1 or 2 arguments
 */
#include "interp.h"
#include "bitblt.h"
#include "screen.h"
#include "machine.h"

static oop_t ctx, home, method, rcvr;
static int32_t ip, sp;
static oop_t start_context;
static int state = RUN_HALTED;
static uint64_t bytecodes;

static oop_t specials[SO_COUNT];
static oop_t special_objects = SPECIAL_OBJECTS;
int interp_trace;

/* Stepping, for the debugger (primitive 138): when step_ctx is about to
 * send its next message (or, with step_any, runs at all), the interpreter
 * sends trap_selector to trap_receiver with that context, as if the
 * context had sent it, and throws away what it answers. With into_pending
 * the next send instead arms step_into, and the next method activated is
 * the one stopped in. */
static oop_t step_ctx = NIL_OOP, trap_receiver = NIL_OOP, trap_selector = NIL_OOP, discard_ctx = NIL_OOP;
static int step_any, into_pending, step_into;

/* Processes: the Semaphore signalled at the start of every slice the
 * host runs (System yield waits on it), and whether every process is
 * waiting, so that there is nothing to run until something is signalled. */
static oop_t frame_semaphore = NIL_OOP;
static int idle;

/* ---- small helpers ------------------------------------------------------ */

static uint32_t cstrlen(const char *s) { uint32_t n = 0; while (s[n]) n++; return n; }

static void say(const char *s) { host_write(s, cstrlen(s)); }

static void fatal(const char *why)
{
    say("balloon: ");
    say(why);
    say("\n");
    state = RUN_HALTED;
}

#define INT(v)     om_int(v)
#define VALUE(o)   om_int_value(o)
#define FIELD(o,i) om_fetch((o), (i))
#define SET(o,i,v) om_store((o), (i), (v))

static inline void  push(oop_t v)     { SET(ctx, ++sp, v); }
static inline oop_t pop(void)         { return FIELD(ctx, sp--); }
static inline oop_t top(void)         { return FIELD(ctx, sp); }
static inline oop_t peek(int n)       { return FIELD(ctx, sp - n); }
static inline void  popn(int n)       { sp -= n; }

static oop_t class_of(oop_t o)
{
    return om_is_int(o) ? specials[SO_CLASS_SMALLINTEGER] : om_class(o);
}

static int is_block(oop_t c) { return om_is_int(FIELD(c, CTX_METHOD)); }

static void store_registers(void)
{
    SET(ctx, CTX_IP, INT(ip));
    SET(ctx, CTX_SP, INT(sp));
}

static void fetch_registers(void)
{
    home = is_block(ctx) ? FIELD(ctx, BLOCK_HOME) : ctx;
    method = FIELD(home, CTX_METHOD);
    rcvr = FIELD(home, CTX_RECEIVER);
    ip = VALUE(FIELD(ctx, CTX_IP));
    sp = VALUE(FIELD(ctx, CTX_SP));
}

static void new_active(oop_t c)
{
    ctx = c;
    fetch_registers();
}

static inline uint8_t next_byte(void) { return om_fetch_byte(method, (uint32_t)ip++); }
static inline oop_t literal(int i) { return FIELD(method, (uint32_t)i + 1); }
static inline oop_t temp(int i) { return FIELD(home, (uint32_t)(CTX_TEMPS + i)); }
static inline void  set_temp(int i, oop_t v) { SET(home, (uint32_t)(CTX_TEMPS + i), v); }

static int32_t header_of(oop_t m) { return VALUE(FIELD(m, 0)); }

/* ---- the method cache ------------------------------------------------------- */

#define CACHE 1024
static struct { oop_t selector, class, method; } cache[CACHE];
static uint32_t cache_collections;

static void flush_cache(void)
{
    for (int i = 0; i < CACHE; i++) cache[i].selector = 0;
}

static oop_t dict_lookup(oop_t dict, oop_t sel)
{
    if (!om_is_object(dict) || om_format(dict) != FMT_POINTERS) return 0;
    uint32_t n = om_pointer_count(dict);
    if (n <= MDICT_SELECTORS) return 0;
    n -= MDICT_SELECTORS;
    uint32_t i = (sel >> 1) % n;
    for (uint32_t k = 0; k < n; k++) {
        oop_t key = FIELD(dict, MDICT_SELECTORS + i);
        if (key == sel) return FIELD(FIELD(dict, MDICT_VALUES), i);
        if (key == NIL_OOP) return 0;
        i = (i + 1) % n;
    }
    return 0;
}

static oop_t lookup(oop_t cls, oop_t sel)
{
    /* a collection may have freed and reused an oop the cache holds */
    uint32_t c = om_stats().collections;
    if (c != cache_collections) { flush_cache(); cache_collections = c; }
    uint32_t h = ((sel ^ cls) >> 1) & (CACHE - 1);
    if (cache[h].selector == sel && cache[h].class == cls) return cache[h].method;
    for (oop_t k = cls; k != NIL_OOP; k = FIELD(k, CLASS_SUPERCLASS)) {
        oop_t m = dict_lookup(FIELD(k, CLASS_METHODS), sel);
        if (m) {
            cache[h].selector = sel;
            cache[h].class = cls;
            cache[h].method = m;
            return m;
        }
    }
    return 0;
}

/* ---- activation and return ---------------------------------------------------- */

static void activate(oop_t m, int argc)
{
    int32_t h = header_of(m);
    if (METHOD_ARGS(h) != (uint32_t)argc) { fatal("wrong number of arguments"); return; }
    store_registers();
    oop_t keep = m;
    om_push_root(&keep);
    oop_t c = om_alloc(specials[SO_CLASS_METHOD_CONTEXT], FMT_POINTERS,
                       CTX_TEMPS + (METHOD_LARGE(h) ? LARGE_FRAME : SMALL_FRAME));
    om_pop_roots(1);
    if (!c) { fatal("out of memory"); return; }
    SET(c, CTX_SENDER, ctx);
    SET(c, CTX_IP, INT(0));
    SET(c, CTX_METHOD, m);
    SET(c, CTX_RECEIVER, peek(argc));
    for (int i = 0; i < argc; i++) SET(c, (uint32_t)(CTX_TEMPS + i), peek(argc - 1 - i));
    popn(argc + 1);
    store_registers();
    ctx = c;
    home = c;
    method = m;
    rcvr = FIELD(c, CTX_RECEIVER);
    ip = 0;
    sp = CTX_TEMPS + (int32_t)METHOD_TEMPS(h) - 1;
    if (step_into) {
        step_into = 0;
        step_ctx = c;
        step_any = 1;
    }
}

static void send_selector(oop_t sel, int argc);

/* Return `value` to context `to`; contexts from the active one up to (not
 * including) `to` are dead: their sender and ip become nil. */
static void return_to(oop_t value, oop_t to)
{
    oop_t c = ctx;
    while (c != to && c != NIL_OOP) {
        oop_t next = FIELD(c, CTX_SENDER);
        /* the context being stepped returns: stop at its sender's next send */
        if (c == step_ctx) { step_ctx = to; step_any = 0; }
        SET(c, CTX_SENDER, NIL_OOP);
        SET(c, CTX_IP, NIL_OOP);
        c = next;
    }
    if (to == NIL_OOP) {
        state = RUN_FINISHED;
        return;
    }
    new_active(to);
    if (to == discard_ctx) {    /* back from a step's trap: as if nothing were sent */
        discard_ctx = NIL_OOP;
        return;
    }
    push(value);
}

static void cannot_return(oop_t value)
{
    push(ctx);
    push(value);
    send_selector(specials[SO_SEL_CANNOT_RETURN], 1);
}

static void method_return(oop_t value)
{
    if (!is_block(ctx)) {
        /* the start context has no sender: that return ends the run */
        return_to(value, FIELD(ctx, CTX_SENDER));
        return;
    }
    /* ^ in a block returns from its home, which must still be running */
    oop_t to = FIELD(home, CTX_SENDER);
    if (to == NIL_OOP || FIELD(home, CTX_IP) == NIL_OOP) { cannot_return(value); return; }
    /* home must be on the active chain */
    oop_t c = ctx;
    while (c != NIL_OOP && c != home) c = FIELD(c, CTX_SENDER);
    if (c == NIL_OOP) { cannot_return(value); return; }
    return_to(value, to);
}

static void block_return(oop_t value)
{
    oop_t to = FIELD(ctx, BLOCK_CALLER);
    if (to == NIL_OOP || FIELD(to, CTX_IP) == NIL_OOP) { cannot_return(value); return; }
    return_to(value, to);
}

/* ---- primitives -----------------------------------------------------------------
 * Each takes its receiver and arguments from the stack. On success it pops
 * them, pushes the result and returns 1; on failure it leaves the stack as
 * it was and returns 0, and the method's own code runs instead. */

static int succeed(int argc, oop_t result)
{
    popn(argc + 1);
    push(result);
    return 1;
}

static int64_t floor_div(int64_t a, int64_t b)
{
    int64_t q = a / b;
    if ((a % b != 0) && ((a < 0) != (b < 0))) q--;
    return q;
}

static int prim_integer(int prim)
{
    oop_t a = peek(1), b = peek(0);
    if (!om_is_int(a) || !om_is_int(b)) return 0;
    int64_t x = VALUE(a), y = VALUE(b), r;
    switch (prim) {
    case 1:  r = x + y; break;
    case 2:  r = x - y; break;
    case 3:  return succeed(1, x <  y ? TRUE_OOP : FALSE_OOP);
    case 4:  return succeed(1, x >  y ? TRUE_OOP : FALSE_OOP);
    case 5:  return succeed(1, x <= y ? TRUE_OOP : FALSE_OOP);
    case 6:  return succeed(1, x >= y ? TRUE_OOP : FALSE_OOP);
    case 7:  return succeed(1, x == y ? TRUE_OOP : FALSE_OOP);
    case 8:  return succeed(1, x != y ? TRUE_OOP : FALSE_OOP);
    case 9:  r = x * y; break;
    case 10: if (y == 0 || x % y != 0) return 0; r = x / y; break;   /* exact only */
    case 11: if (y == 0) return 0; r = x - floor_div(x, y) * y; break;
    case 12: if (y == 0) return 0; r = floor_div(x, y); break;
    case 13: if (y == 0) return 0; r = x / y; break;                 /* quo: truncates */
    case 14: r = x & y; break;
    case 15: r = x | y; break;
    case 16: r = x ^ y; break;
    case 17:
        if (y >= 0) { if (y > 31) return 0; r = x * ((int64_t)1 << y); }
        else r = y < -31 ? (x < 0 ? -1 : 0) : x >> -y;
        break;
    default: return 0;
    }
    if (!om_int_fits(r)) return 0;
    return succeed(1, INT((int32_t)r));
}

/* Floats (primitives 40 to 54, as the Blue Book numbers them): a Float is
 * an object of four 16-bit words holding an IEEE double, least significant
 * word first. The primitives take a SmallInteger argument as a Float too;
 * anything else fails, and Smalltalk coerces it (Number>>retry:coercing:). */
static int float_of(oop_t o, double *d)
{
    if (om_is_int(o)) { *d = (double)VALUE(o); return 1; }
    if (class_of(o) != specials[SO_CLASS_FLOAT] || om_format(o) != FMT_WORDS || om_word_count(o) != 4) return 0;
    __builtin_memcpy(d, om_words(o), 8);
    return 1;
}

static int push_float(int argc, double d)
{
    oop_t f = om_alloc(specials[SO_CLASS_FLOAT], FMT_WORDS, 4);
    if (!f) return 0;
    __builtin_memcpy(om_words(f), &d, 8);
    return succeed(argc, f);
}

static uint64_t bits_of(double d) { uint64_t b; __builtin_memcpy(&b, &d, 8); return b; }
static double of_bits(uint64_t b) { double d; __builtin_memcpy(&d, &b, 8); return d; }

/* 2 to the n, for n from -1022 to 1023 */
static double two_to(int n) { return of_bits((uint64_t)(n + 1023) << 52); }

static double times_two_power(double d, int32_t n)
{
    while (n > 1023)  { d *= two_to(1023);  n -= 1023; if (n > 4000) n = 4000; }
    while (n < -1022) { d *= two_to(-1022); n += 1022; if (n < -4000) n = -4000; }
    return d * two_to(n);
}

/* The exponent e of d, with 1 <= |d| / 2^e < 2; 0 for 0, infinities and NaNs. */
static int32_t exponent_of(double d)
{
    if (d == 0 || d != d || d - d != 0) return 0;
    int32_t e = (int32_t)((bits_of(d) >> 52) & 0x7FF);
    if (e) return e - 1023;
    int32_t k = -1022;                       /* subnormal */
    if (d < 0) d = -d;
    while (d < two_to(-1022)) { d *= 2; k--; }
    return k;
}

static int prim_float(int prim, int argc)
{
    double x, y;
    if (prim == 40) {
        if (argc != 0 || !om_is_int(peek(0))) return 0;
        return push_float(0, (double)VALUE(peek(0)));
    }
    if (om_is_int(peek(argc)) || !float_of(peek(argc), &x)) return 0;
    if (prim <= 50 || prim == 54) {
        if (argc != 1 || !float_of(peek(0), &y)) return 0;
    } else if (argc != 0) return 0;
    switch (prim) {
    case 41: return push_float(1, x + y);
    case 42: return push_float(1, x - y);
    case 43: return succeed(1, x <  y ? TRUE_OOP : FALSE_OOP);
    case 44: return succeed(1, x >  y ? TRUE_OOP : FALSE_OOP);
    case 45: return succeed(1, x <= y ? TRUE_OOP : FALSE_OOP);
    case 46: return succeed(1, x >= y ? TRUE_OOP : FALSE_OOP);
    case 47: return succeed(1, x == y ? TRUE_OOP : FALSE_OOP);
    case 48: return succeed(1, x != y ? TRUE_OOP : FALSE_OOP);
    case 49: return push_float(1, x * y);
    case 50: if (y == 0) return 0; return push_float(1, x / y);
    case 51: {   /* truncated, if it is a SmallInteger */
        double t = __builtin_trunc(x);
        if (!(t >= -1073741824.0 && t <= 1073741823.0)) return 0;
        return succeed(0, INT((int32_t)t));
    }
    case 52: if (x - x != 0) return 0; return push_float(0, x - __builtin_trunc(x));
    case 53: return succeed(0, INT(exponent_of(x)));
    case 54: if (!om_is_int(peek(0))) return 0; return push_float(1, times_two_power(x, VALUE(peek(0))));
    }
    return 0;
}

/* The indexable part of an object: its kind, where it starts, and how long. */
static int indexable(oop_t o, int *kind, uint32_t *fixed, uint32_t *count)
{
    if (om_is_int(o)) return 0;
    oop_t f = FIELD(class_of(o), CLASS_FORMAT);
    if (!om_is_int(f) || !FORMAT_INDEXABLE(VALUE(f))) return 0;
    *kind = om_format(o);
    switch (*kind) {
    case FMT_POINTERS: *fixed = FORMAT_FIXED(VALUE(f)); *count = om_pointer_count(o) - *fixed; return 1;
    case FMT_WORDS:    *fixed = 0; *count = om_word_count(o); return 1;
    default:           *fixed = 0; *count = om_byte_count(o); return 1;
    }
}

static int index_arg(oop_t i, uint32_t count, uint32_t *out)
{
    if (!om_is_int(i) || VALUE(i) < 1 || (uint32_t)VALUE(i) > count) return 0;
    *out = (uint32_t)VALUE(i) - 1;
    return 1;
}

static int prim_at(int strings)
{
    int kind; uint32_t fixed, count, i;
    oop_t o = peek(1);
    if (!indexable(o, &kind, &fixed, &count) || !index_arg(peek(0), count, &i)) return 0;
    if (kind == FMT_POINTERS) return strings ? 0 : succeed(1, FIELD(o, fixed + i));
    if (kind == FMT_WORDS) return strings ? 0 : succeed(1, INT(om_fetch_word(o, i)));
    uint8_t b = om_fetch_byte(o, i);
    return succeed(1, strings ? FIELD(specials[SO_CHARACTER_TABLE], b) : INT(b));
}

static int prim_at_put(int strings)
{
    int kind; uint32_t fixed, count, i;
    oop_t o = peek(2), v = peek(0);
    if (!indexable(o, &kind, &fixed, &count) || !index_arg(peek(1), count, &i)) return 0;
    if (kind == FMT_POINTERS) {
        if (strings) return 0;
        SET(o, fixed + i, v);
    } else if (kind == FMT_WORDS) {
        if (strings || !om_is_int(v) || VALUE(v) < 0 || VALUE(v) > 0xFFFF) return 0;
        om_store_word(o, i, (uint16_t)VALUE(v));
    } else {
        int32_t b;
        if (strings) {
            if (class_of(v) != specials[SO_CLASS_CHARACTER]) return 0;
            b = VALUE(FIELD(v, CHAR_VALUE));
        } else {
            if (!om_is_int(v)) return 0;
            b = VALUE(v);
        }
        if (b < 0 || b > 255) return 0;
        om_store_byte(o, i, (uint8_t)b);
    }
    return succeed(2, v);
}

static int prim_size(void)
{
    int kind; uint32_t fixed, count;
    if (!indexable(peek(0), &kind, &fixed, &count)) return 0;
    return succeed(0, INT((int32_t)count));
}

static int prim_new(int argc)
{
    oop_t cls = peek(argc);
    if (om_is_int(cls) || om_format(cls) != FMT_POINTERS || om_pointer_count(cls) <= CLASS_FORMAT) return 0;
    oop_t f = FIELD(cls, CLASS_FORMAT);
    if (!om_is_int(f)) return 0;
    int32_t spec = VALUE(f);
    uint32_t n = 0;
    if (argc == 1) {
        oop_t a = peek(0);
        if (!FORMAT_INDEXABLE(spec) || !om_is_int(a) || VALUE(a) < 0 || VALUE(a) > (1 << 24)) return 0;
        n = (uint32_t)VALUE(a);
    }
    int kind = (int)FORMAT_KIND(spec);
    if (kind == FMT_METHOD) return 0;
    oop_t o = om_alloc(cls, kind, kind == FMT_POINTERS ? FORMAT_FIXED(spec) + n : n);
    if (!o) return 0;
    return succeed(argc, o);
}

/* CompiledMethod newMethod: numberOfBytes header: aSmallInteger */
static int prim_new_method(void)
{
    oop_t cls = peek(2), n = peek(1), h = peek(0);
    if (!om_is_int(n) || !om_is_int(h) || VALUE(n) < 0) return 0;
    oop_t m = om_alloc_method(cls, 1 + METHOD_LITERALS(VALUE(h)), (uint32_t)VALUE(n));
    if (!m) return 0;
    SET(m, 0, h);
    return succeed(2, m);
}

static int prim_inst_var(int put)
{
    oop_t o = peek(put ? 2 : 1);
    uint32_t i;
    if (om_is_int(o) || !index_arg(peek(put ? 1 : 0), om_pointer_count(o), &i)) return 0;
    if (!put) return succeed(1, FIELD(o, i));
    SET(o, i, peek(0));
    return succeed(2, peek(0));
}

static int prim_block_copy(void)
{
    oop_t c = peek(1), n = peek(0);
    if (!om_is_int(n)) return 0;
    oop_t h = is_block(c) ? FIELD(c, BLOCK_HOME) : c;
    oop_t b = om_alloc(specials[SO_CLASS_BLOCK_CONTEXT], FMT_POINTERS, om_pointer_count(h));
    if (!b) return 0;
    SET(b, BLOCK_ARG_COUNT, n);
    /* the block's code starts after the two-byte jump that follows this send */
    SET(b, BLOCK_INITIAL_IP, INT(ip + 2));
    SET(b, BLOCK_HOME, h);
    return succeed(1, b);
}

static int prim_value(int argc)
{
    oop_t b = peek(argc);
    if (class_of(b) != specials[SO_CLASS_BLOCK_CONTEXT] || FIELD(b, BLOCK_ARG_COUNT) != INT(argc)) return 0;
    for (int i = 0; i < argc; i++) SET(b, (uint32_t)(CTX_TEMPS + i), peek(argc - 1 - i));
    SET(b, CTX_IP, FIELD(b, BLOCK_INITIAL_IP));
    SET(b, CTX_SP, INT(CTX_TEMPS + argc - 1));
    popn(argc + 1);
    store_registers();
    SET(b, BLOCK_CALLER, ctx);
    new_active(b);
    return 1;
}

static int prim_value_with_arguments(void)
{
    oop_t b = peek(1), a = peek(0);
    if (class_of(b) != specials[SO_CLASS_BLOCK_CONTEXT] || class_of(a) != specials[SO_CLASS_ARRAY]) return 0;
    uint32_t n = om_pointer_count(a);
    if (FIELD(b, BLOCK_ARG_COUNT) != INT((int32_t)n)) return 0;
    for (uint32_t i = 0; i < n; i++) SET(b, CTX_TEMPS + i, FIELD(a, i));
    SET(b, CTX_IP, FIELD(b, BLOCK_INITIAL_IP));
    SET(b, CTX_SP, INT(CTX_TEMPS + (int32_t)n - 1));
    popn(2);
    store_registers();
    SET(b, BLOCK_CALLER, ctx);
    new_active(b);
    return 1;
}

static void execute(oop_t m, int argc);

/* perform: selector with: ... — the selector sits under the arguments */
static int prim_perform(int argc)
{
    oop_t sel = peek(argc - 1);
    oop_t m = lookup(class_of(peek(argc)), sel);
    if (m && METHOD_ARGS(header_of(m)) != (uint32_t)(argc - 1)) return 0;
    for (int i = argc - 1; i > 0; i--) SET(ctx, (uint32_t)(sp - i), peek(i - 1));
    popn(1);
    send_selector(sel, argc - 1);
    return 1;
}

static int prim_perform_with_arguments(void)
{
    oop_t sel = peek(1), args = peek(0);
    if (class_of(args) != specials[SO_CLASS_ARRAY]) return 0;
    uint32_t n = om_pointer_count(args);
    oop_t m = lookup(class_of(peek(2)), sel);
    if (m && METHOD_ARGS(header_of(m)) != n) return 0;
    if (sp + (int32_t)n > (int32_t)om_pointer_count(ctx) - 1) return 0;
    popn(2);
    for (uint32_t i = 0; i < n; i++) push(FIELD(args, i));
    send_selector(sel, (int)n);
    return 1;
}

/* Files (primitives 150 to 155, and 158), through host_file: names are Strings. */
static int is_string(oop_t o) { return !om_is_int(o) && om_format(o) == FMT_BYTES; }

static int prim_file(int prim, int argc)
{
    oop_t name = argc >= 1 ? peek(argc - 1) : NIL_OOP;
    if (prim == 150) {           /* FileDirectory primNames */
        if (argc != 0) return 0;
        int32_t n = host_file(FILE_NAMES, 0, 0, 0, 0);
        if (n < 0) return 0;
        oop_t s = om_alloc(specials[SO_CLASS_STRING], FMT_BYTES, (uint32_t)n);
        if (!s) return 0;
        if (n && host_file(FILE_NAMES, 0, 0, om_bytes(s), (uint32_t)n) != n) return 0;
        return succeed(0, s);
    }
    if (argc < 1 || !is_string(name)) return 0;
    switch (prim) {
    case 151: {                  /* primRead: name — a String, or failure if there is no such file */
        if (argc != 1) return 0;
        int32_t n = host_file(FILE_SIZE, om_bytes(name), om_byte_count(name), 0, 0);
        if (n < 0) return 0;
        oop_t s = om_alloc(specials[SO_CLASS_STRING], FMT_BYTES, (uint32_t)n);
        if (!s) return 0;
        name = peek(0);          /* the collector may have moved it */
        if (n && host_file(FILE_READ, om_bytes(name), om_byte_count(name), om_bytes(s), (uint32_t)n) != n) return 0;
        return succeed(1, s);
    }
    case 152: {                  /* primWrite: name contents: aString */
        oop_t data = peek(0);
        if (argc != 2 || !is_string(data)) return 0;
        if (!host_file(FILE_WRITE, om_bytes(name), om_byte_count(name), om_bytes(data), om_byte_count(data))) return 0;
        return succeed(2, TRUE_OOP);
    }
    case 153:                    /* primDelete: name */
        if (argc != 1 || !host_file(FILE_DELETE, om_bytes(name), om_byte_count(name), 0, 0)) return 0;
        return succeed(1, TRUE_OOP);
    case 154: {                  /* primRename: name to: newName */
        oop_t to = peek(0);
        if (argc != 2 || !is_string(to)) return 0;
        if (!host_file(FILE_RENAME, om_bytes(name), om_byte_count(name), om_bytes(to), om_byte_count(to))) return 0;
        return succeed(2, TRUE_OOP);
    }
    case 155:                    /* primExport: name */
        if (argc != 1 || !host_file(FILE_EXPORT, om_bytes(name), om_byte_count(name), 0, 0)) return 0;
        return succeed(1, TRUE_OOP);
    case 158:                    /* primPrint: name */
        if (argc != 1 || !host_file(FILE_PRINT, om_bytes(name), om_byte_count(name), 0, 0)) return 0;
        return succeed(1, TRUE_OOP);
    }
    return 0;
}

/* Sound (primitives 161 and 162), through host_sound:
 *   Sound primNote: pitch velocity: v at: ms for: length
 *   Sound primSilence */
static int prim_sound(int prim, int argc)
{
    if (prim == 162) return argc == 0 && host_sound(SOUND_SILENCE, 0, 0, 0, 0) && succeed(0, peek(0));
    if (argc != 4) return 0;
    int32_t v[4];
    for (int i = 0; i < 4; i++) {
        oop_t o = peek(3 - i);
        if (!om_is_int(o)) return 0;
        v[i] = VALUE(o);
    }
    if (v[0] < 0 || v[0] > 127 || v[1] < 1 || v[1] > 127 || v[2] < 0 || v[3] < 1 || v[3] > 600000) return 0;
    if (!host_sound(SOUND_NOTE, v[0], v[1], v[2], v[3])) return 0;
    return succeed(4, peek(4));
}

static int prim_host_write(void)
{
    oop_t s = peek(0);
    if (om_is_int(s) || om_format(s) != FMT_BYTES) return 0;
    uint32_t n = om_byte_count(s);
    char buf[256];
    for (uint32_t i = 0; i < n; ) {
        uint32_t k = 0;
        while (k < sizeof buf && i < n) buf[k++] = (char)om_fetch_byte(s, i++);
        host_write(buf, k);
    }
    return succeed(1, peek(1));
}

/* ---- graphics and input -------------------------------------------------------- */

static int int_field(oop_t o, uint32_t i, int32_t *out)
{
    oop_t v = FIELD(o, i);
    if (!om_is_int(v)) return 0;
    *out = VALUE(v);
    return 1;
}

/* A Form's bits as a form_t, for BitBlt: a Bitmap of 16-bit words, big
 * enough for its width and height. */
static int form_of(oop_t f, form_t *out, oop_t *bits)
{
    int32_t w, h;
    if (!om_is_object(f) || om_format(f) != FMT_POINTERS || om_pointer_count(f) < 3) return 0;
    oop_t b = FIELD(f, FORM_BITS);
    if (!om_is_object(b) || om_format(b) != FMT_WORDS) return 0;
    if (!int_field(f, FORM_WIDTH, &w) || !int_field(f, FORM_HEIGHT, &h) || w < 0 || h < 0) return 0;
    int raster = (w + 15) / 16;
    if (om_word_count(b) < (uint32_t)(raster * h)) return 0;
    out->bits = om_words(b);
    out->width = w;
    out->height = h;
    out->raster = raster;
    *bits = b;
    return 1;
}

static int prim_copy_bits(void)
{
    oop_t bb = peek(0);
    if (!om_is_object(bb) || om_format(bb) != FMT_POINTERS || om_pointer_count(bb) < BB_FIELDS) return 0;
    form_t dest, source;
    oop_t dest_bits, source_bits;
    uint16_t halftone[16];
    bitblt_t b;
    if (!form_of(FIELD(bb, BB_DEST), &dest, &dest_bits) || dest.width > SCREEN_MAX_W) return 0;
    b.dest = &dest;
    b.source = 0;
    if (FIELD(bb, BB_SOURCE) != NIL_OOP) {
        if (!form_of(FIELD(bb, BB_SOURCE), &source, &source_bits)) return 0;
        b.source = &source;
    }
    b.halftone = 0;
    if (FIELD(bb, BB_HALFTONE) != NIL_OOP) {
        form_t ht;
        oop_t ht_bits;
        if (!form_of(FIELD(bb, BB_HALFTONE), &ht, &ht_bits) || ht.width < 16 || ht.height < 16) return 0;
        for (int i = 0; i < 16; i++) halftone[i] = ht.bits[i * ht.raster];
        b.halftone = halftone;
    }
    int32_t v[11];
    for (int i = 0; i < 11; i++)
        if (!int_field(bb, (uint32_t)(BB_RULE + i), &v[i])) return 0;
    if (v[0] < 0 || v[0] > 15) return 0;
    b.rule = v[0];
    b.dest_x = v[1]; b.dest_y = v[2]; b.width = v[3]; b.height = v[4];
    b.source_x = v[5]; b.source_y = v[6];
    b.clip_x = v[7]; b.clip_y = v[8]; b.clip_width = v[9]; b.clip_height = v[10];
    copy_bits(&b);
    if (display_form != NIL_OOP && FIELD(display_form, FORM_BITS) == dest_bits) screen_dirty = 1;
    return succeed(0, bb);
}

static int prim_point(int32_t x, int32_t y, int argc)
{
    oop_t p = om_alloc(specials[SO_CLASS_POINT], FMT_POINTERS, 2);
    if (!p) return 0;
    SET(p, POINT_X, INT(x));
    SET(p, POINT_Y, INT(y));
    return succeed(argc, p);
}

static int prim_be_cursor(void)
{
    form_t f;
    oop_t bits;
    if (!form_of(peek(0), &f, &bits) || f.width < 16 || f.height < 16) return 0;
    for (int i = 0; i < 16; i++) cursor_bits[i] = f.bits[i * f.raster];
    screen_dirty = 1;
    return succeed(0, peek(0));
}

static int prim_be_display(void)
{
    form_t f;
    oop_t bits;
    if (screen_w == 0 || !form_of(peek(0), &f, &bits)) return 0;
    display_form = peek(0);
    screen_dirty = 1;
    return succeed(0, peek(0));
}

static int prim_keyboard_next(void)
{
    uint32_t ch;
    if (!key_pop(&ch)) return succeed(0, NIL_OOP);
    return succeed(0, FIELD(specials[SO_CHARACTER_TABLE], ch & 255));
}

/* A MethodContext set to begin its method again: its arguments kept,
 * its other temporaries and its stack emptied. */
static void reset_context(oop_t x)
{
    int32_t h = header_of(FIELD(x, CTX_METHOD));
    uint32_t n = om_pointer_count(x);
    for (uint32_t i = CTX_TEMPS + METHOD_ARGS(h); i < n; i++) SET(x, i, NIL_OOP);
    SET(x, CTX_IP, INT(0));
    SET(x, CTX_SP, INT(CTX_TEMPS + (int32_t)METHOD_TEMPS(h) - 1));
}

/* Begin the receiver, a MethodContext on the active chain, again: every
 * context above it is abandoned; its arguments stay, its other temporaries
 * and its stack are emptied, and it runs from its first bytecode. */
static int prim_restart(void)
{
    oop_t x = peek(0);
    if (!om_is_object(x) || class_of(x) != specials[SO_CLASS_METHOD_CONTEXT]) return 0;
    oop_t c = ctx;
    while (c != NIL_OOP && c != x) c = FIELD(c, CTX_SENDER);
    if (c != x || FIELD(x, CTX_IP) == NIL_OOP) return 0;
    c = ctx;
    while (c != x) {
        oop_t next = FIELD(c, CTX_SENDER);
        SET(c, CTX_SENDER, NIL_OOP);
        SET(c, CTX_IP, NIL_OOP);
        c = next;
    }
    reset_context(x);
    step_ctx = NIL_OOP;
    discard_ctx = NIL_OOP;
    new_active(x);
    return 1;
}

static int is_send(uint8_t b)
{
    /* blockCopy: (200) only makes a block: not a message worth stopping at */
    return (b >= 131 && b <= 134) || (b >= 176 && b != 200);
}

/* The stepped context is at a send: stop there, by sending the trap. */
static void step_trap(void)
{
    oop_t c = ctx;
    /* no room on its stack for the trap's receiver and argument: wait
     * for the next send */
    if (sp + 2 >= (int32_t)om_pointer_count(c)) return;
    step_ctx = NIL_OOP;
    store_registers();
    push(trap_receiver);
    push(c);
    discard_ctx = c;
    send_selector(trap_selector, 1);
}

/* Smalltalk snapshot: collect, then save the memory with this context
 * answering true (as it will when resumed); here it answers false, or nil
 * if the host keeps no snapshots. */
static int prim_snapshot(void)
{
    om_collect();
    popn(1);
    push(TRUE_OOP);
    store_registers();
    int ok = snapshot_write(ctx, start_context);
    popn(1);
    push(ok ? FALSE_OOP : NIL_OOP);
    return 1;
}

/* ---- processes (Blue Book chapter 29) ----------------------------------------------- */

static oop_t scheduler(void) { return FIELD(specials[SO_PROCESSOR], ASSOC_VALUE); }
static int has_processes(void) { return om_is_object(scheduler()) && scheduler() != NIL_OOP; }
static oop_t active_process(void) { return FIELD(scheduler(), SCHED_ACTIVE); }
static int32_t priority_of(oop_t p) { return VALUE(FIELD(p, PROC_PRIORITY)); }

static int list_empty(oop_t list) { return FIELD(list, LIST_FIRST) == NIL_OOP; }

static void add_last(oop_t list, oop_t p)
{
    if (list_empty(list)) SET(list, LIST_FIRST, p);
    else SET(FIELD(list, LIST_LAST), LINK_NEXT, p);
    SET(list, LIST_LAST, p);
    SET(p, PROC_LIST, list);
}

static oop_t remove_first(oop_t list)
{
    oop_t p = FIELD(list, LIST_FIRST);
    oop_t next = FIELD(p, LINK_NEXT);
    SET(list, LIST_FIRST, next);
    if (next == NIL_OOP) SET(list, LIST_LAST, NIL_OOP);
    SET(p, LINK_NEXT, NIL_OOP);
    SET(p, PROC_LIST, NIL_OOP);
    return p;
}

static void remove_link(oop_t list, oop_t p)
{
    if (FIELD(list, LIST_FIRST) == p) { remove_first(list); return; }
    for (oop_t q = FIELD(list, LIST_FIRST); q != NIL_OOP; q = FIELD(q, LINK_NEXT)) {
        if (FIELD(q, LINK_NEXT) == p) {
            SET(q, LINK_NEXT, FIELD(p, LINK_NEXT));
            if (FIELD(list, LIST_LAST) == p) SET(list, LIST_LAST, q);
            SET(p, LINK_NEXT, NIL_OOP);
            SET(p, PROC_LIST, NIL_OOP);
            return;
        }
    }
}

static oop_t run_list(int32_t priority)
{
    oop_t lists = FIELD(scheduler(), SCHED_LISTS);
    uint32_t n = om_pointer_count(lists);
    if (priority < 1) priority = 1;
    if ((uint32_t)priority > n) priority = (int32_t)n;
    return FIELD(lists, (uint32_t)priority - 1);
}

/* The active process stops: its context is kept in it. */
static void save_active(void)
{
    store_registers();
    SET(active_process(), PROC_CONTEXT, ctx);
}

static void switch_to(oop_t p)
{
    SET(scheduler(), SCHED_ACTIVE, p);
    oop_t c = FIELD(p, PROC_CONTEXT);
    SET(p, PROC_CONTEXT, NIL_OOP);
    idle = 0;
    new_active(c);
}

/* The process of highest priority ready to run, taken off its list, or nil. */
static oop_t wake_highest(void)
{
    oop_t lists = FIELD(scheduler(), SCHED_LISTS);
    for (uint32_t i = om_pointer_count(lists); i > 0; i--) {
        oop_t l = FIELD(lists, i - 1);
        if (!list_empty(l)) return remove_first(l);
    }
    return NIL_OOP;
}

/* The active process has stopped (saved, and put where it waits, if
 * anywhere): run the next, or with none, wait for the next slice. */
static void run_next(void)
{
    oop_t p = wake_highest();
    if (p != NIL_OOP) { switch_to(p); return; }
    idle = 1;
    yield_requested = 1;
}

/* p, suspended, may run: now, if more urgent than the active process. */
static void resume_process(oop_t p)
{
    if (idle) { switch_to(p); return; }
    if (priority_of(p) > priority_of(active_process())) {
        save_active();
        add_last(run_list(priority_of(active_process())), active_process());
        switch_to(p);
    } else {
        add_last(run_list(priority_of(p)), p);
    }
}

static void signal_semaphore(oop_t s)
{
    if (list_empty(s)) SET(s, SEM_EXCESS, INT(VALUE(FIELD(s, SEM_EXCESS)) + 1));
    else resume_process(remove_first(s));
}

static int prim_signal(void)
{
    oop_t s = peek(0);
    if (!has_processes() || om_is_int(s) || om_pointer_count(s) < 3) return 0;
    succeed(0, s);
    signal_semaphore(s);
    return 1;
}

static int prim_wait(void)
{
    oop_t s = peek(0);
    if (!has_processes() || om_is_int(s) || om_pointer_count(s) < 3) return 0;
    int32_t excess = VALUE(FIELD(s, SEM_EXCESS));
    succeed(0, s);
    if (excess > 0) { SET(s, SEM_EXCESS, INT(excess - 1)); return 1; }
    save_active();
    add_last(s, active_process());
    run_next();
    return 1;
}

static int prim_resume(void)
{
    oop_t p = peek(0);
    if (!has_processes() || om_is_int(p) || om_pointer_count(p) < 4) return 0;
    /* only a suspended process: not active, not waiting anywhere, with a context */
    if (p == active_process() || FIELD(p, PROC_LIST) != NIL_OOP || FIELD(p, PROC_CONTEXT) == NIL_OOP) return 0;
    succeed(0, p);
    resume_process(p);
    return 1;
}

static int prim_suspend(void)
{
    oop_t p = peek(0);
    if (!has_processes() || om_is_int(p) || om_pointer_count(p) < 4) return 0;
    if (p == active_process()) {
        succeed(0, NIL_OOP);
        save_active();
        run_next();
        return 1;
    }
    oop_t list = FIELD(p, PROC_LIST);
    if (list == NIL_OOP) return 0;
    remove_link(list, p);
    return succeed(0, p);
}

/* At the start of every slice: every process waiting on the frame
 * Semaphore goes on (System yield). */
static void signal_frame(void)
{
    if (frame_semaphore == NIL_OOP || !has_processes()) return;
    while (!list_empty(frame_semaphore)) resume_process(remove_first(frame_semaphore));
}

static int primitive(int prim, int argc)
{
    switch (prim) {
    case 1: case 2: case 3: case 4: case 5: case 6: case 7: case 8: case 9:
    case 10: case 11: case 12: case 13: case 14: case 15: case 16: case 17:
        return argc == 1 && prim_integer(prim);
    case 40: case 41: case 42: case 43: case 44: case 45: case 46: case 47: case 48:
    case 49: case 50: case 51: case 52: case 53: case 54:
        return prim_float(prim, argc);
    case 60: return argc == 1 && prim_at(0);
    case 61: return argc == 2 && prim_at_put(0);
    case 62: return argc == 0 && prim_size();
    case 63: return argc == 1 && prim_at(1);
    case 64: return argc == 2 && prim_at_put(1);
    case 68: {   /* objectAt: — a CompiledMethod's header and literals */
        uint32_t i; oop_t m = peek(1);
        if (argc != 1 || om_is_int(m) || om_format(m) != FMT_METHOD || !index_arg(peek(0), om_pointer_count(m), &i)) return 0;
        return succeed(1, FIELD(m, i));
    }
    case 69: {
        uint32_t i; oop_t m = peek(2);
        if (argc != 2 || om_is_int(m) || om_format(m) != FMT_METHOD || !index_arg(peek(1), om_pointer_count(m), &i)) return 0;
        SET(m, i, peek(0));
        return succeed(2, peek(0));
    }
    case 70: return argc == 0 && prim_new(0);
    case 71: return argc == 1 && prim_new(1);
    case 72: {
        oop_t a = peek(1), b = peek(0);
        if (argc != 1 || !om_is_object(a) || !om_is_object(b)) return 0;
        om_become(a, b);
        flush_cache();
        return succeed(1, a);
    }
    case 73: return argc == 1 && prim_inst_var(0);
    case 74: return argc == 2 && prim_inst_var(1);
    case 75: return argc == 0 && succeed(0, INT((int32_t)(peek(0) >> 1)));
    case 79: return argc == 2 && prim_new_method();
    case 80: return argc == 1 && prim_block_copy();
    case 81: return prim_value(argc);
    case 82: return argc == 1 && prim_value_with_arguments();
    case 83: return argc >= 1 && prim_perform(argc);
    case 84: return argc == 2 && prim_perform_with_arguments();
    case 85: return argc == 0 && prim_signal();
    case 86: return argc == 0 && prim_wait();
    case 87: return argc == 0 && prim_resume();
    case 88: return argc == 0 && prim_suspend();
    case 89: flush_cache(); return succeed(argc, peek(argc));
    case 90: return argc == 0 && screen_w && prim_point(sensor_x, sensor_y, 0);
    case 96: return argc == 0 && prim_copy_bits();
    case 97: return argc == 0 && prim_snapshot();
    case 101: return argc == 0 && prim_be_cursor();
    case 102: return argc == 0 && prim_be_display();
    case 110: return argc == 1 && succeed(1, peek(1) == peek(0) ? TRUE_OOP : FALSE_OOP);
    case 111: return argc == 0 && succeed(0, class_of(peek(0)));
    case 113: state = RUN_QUIT; return 1;
    case 114: state = RUN_HALTED; return 1;
    case 128: return argc == 1 && prim_host_write();
    case 150: case 151: case 152: case 153: case 154: case 155: case 158: return prim_file(prim, argc);
    case 130: return argc == 0 && screen_w && prim_point(screen_w, screen_h, 0);
    case 131: return argc == 0 && succeed(0, INT(sensor_buttons));
    case 132: return argc == 0 && prim_keyboard_next();
    case 133: return argc == 0 && succeed(0, INT((int32_t)clock_ms));
    case 161: case 162: return prim_sound(prim, argc);
    case 156: return argc == 0 && succeed(0, INT(local_seconds));   /* Time secondsOfDay */
    case 157: return argc == 0 && succeed(0, INT(edition));         /* System edition */
    case 159: return argc == 0 && succeed(0, INT((int32_t)(input_events & 0x3FFFFFFF)));   /* Sensor eventCount */
    case 160: {  /* System saveRequested: answers whether the host asked, and forgets it */
        if (argc != 0) return 0;
        int r = save_requested;
        save_requested = 0;
        return succeed(0, r ? TRUE_OOP : FALSE_OOP);
    }
    case 134: yield_requested = 1; return succeed(argc, peek(argc));
    case 136: {  /* executeMethod: a CompiledMethod of no arguments, with the receiver as self */
        oop_t m = peek(0);
        if (argc != 1 || om_is_int(m) || om_format(m) != FMT_METHOD || METHOD_ARGS(header_of(m)) != 0) return 0;
        popn(1);
        activate(m, 0);
        return 1;
    }
    case 137:   /* aMethodContext restart */
        return argc == 0 && prim_restart();
    case 138:   /* Debugger armStep: aContext into: aBoolean selector: aSymbol */
        if (argc != 3 || om_is_int(peek(2))) return 0;
        trap_receiver = peek(3);
        step_ctx = peek(2);
        into_pending = peek(1) == TRUE_OOP;
        trap_selector = peek(0);
        step_any = 0;
        step_into = 0;
        return succeed(3, peek(3));
    case 139: host_forget(); return succeed(argc, peek(argc));   /* forget the saved snapshot */
    case 140: {  /* aMethodContext reset: to begin again, in a suspended process */
        oop_t x = peek(0);
        if (argc != 0 || !om_is_object(x) || class_of(x) != specials[SO_CLASS_METHOD_CONTEXT]) return 0;
        reset_context(x);
        return succeed(0, x);
    }
    case 142:   /* the active process ends: as suspend, but its context is let go */
        if (argc != 0 || !has_processes() || peek(0) != active_process()) return 0;
        succeed(0, NIL_OOP);
        store_registers();
        SET(active_process(), PROC_CONTEXT, NIL_OOP);
        run_next();
        return 1;
    case 141:   /* System frameSemaphore: aSemaphore, signalled at every slice */
        if (argc != 1) return 0;
        frame_semaphore = peek(0);
        return succeed(1, peek(1));
    case 135:   /* System progress: done of: total */
        if (argc != 2 || !om_is_int(peek(1)) || !om_is_int(peek(0))) return 0;
        progress_done = VALUE(peek(1));
        progress_total = VALUE(peek(0));
        return succeed(2, peek(2));
    default:  return 0;
    }
}

/* ---- sending ---------------------------------------------------------------------- */

static void does_not_understand(oop_t sel, int argc, oop_t cls)
{
    oop_t args = om_alloc(specials[SO_CLASS_ARRAY], FMT_POINTERS, (uint32_t)argc);
    if (!args) { fatal("out of memory"); return; }
    om_push_root(&args);
    oop_t msg = om_alloc(specials[SO_CLASS_MESSAGE], FMT_POINTERS, 2);
    om_pop_roots(1);
    if (!msg) { fatal("out of memory"); return; }
    for (int i = 0; i < argc; i++) SET(args, (uint32_t)i, peek(argc - 1 - i));
    SET(msg, MESSAGE_SELECTOR, sel);
    SET(msg, MESSAGE_ARGUMENTS, args);
    popn(argc);
    push(msg);
    oop_t m = lookup(cls, specials[SO_SEL_DOES_NOT_UNDERSTAND]);
    if (!m) { fatal("doesNotUnderstand: is not understood"); return; }
    execute(m, 1);
}

static void execute(oop_t m, int argc)
{
    int prim = (int)METHOD_PRIMITIVE(header_of(m));
    if (prim && primitive(prim, argc)) return;
    if (state != RUN_RUNNING) return;
    activate(m, argc);
}

#ifndef __wasm__
#include <stdio.h>
static void trace(oop_t sel, oop_t cls)
{
    oop_t name = om_pointer_count(cls) > CLASS_NAME ? FIELD(cls, CLASS_NAME) : NIL_OOP;
    if (om_is_object(name) && om_format(name) != FMT_BYTES) name = FIELD(name, CLASS_NAME);   /* a metaclass: its class's name */
    int depth = 0;
    for (oop_t c = ctx; c != NIL_OOP && depth < 60; c = FIELD(c, CTX_SENDER)) depth++;
    fprintf(stderr, "%*s", depth, "");
    if (om_is_object(name) && om_format(name) == FMT_BYTES)
        for (uint32_t i = 0; i < om_byte_count(name); i++) fputc(om_fetch_byte(name, i), stderr);
    fputs(">>", stderr);
    for (uint32_t i = 0; i < om_byte_count(sel); i++) fputc(om_fetch_byte(sel, i), stderr);
    fputc('\n', stderr);
}
#else
static void trace(oop_t sel, oop_t cls) { (void)sel; (void)cls; }
#endif

static void send_to_class(oop_t sel, int argc, oop_t cls)
{
    if (interp_trace) trace(sel, cls);
    oop_t m = lookup(cls, sel);
    if (!m) { does_not_understand(sel, argc, cls); return; }
    execute(m, argc);
}

static void send_selector(oop_t sel, int argc)
{
    send_to_class(sel, argc, class_of(peek(argc)));
}

static void send_super(oop_t sel, int argc)
{
    int32_t h = header_of(method);
    oop_t assoc = literal((int)METHOD_LITERALS(h) - 1);
    send_to_class(sel, argc, FIELD(FIELD(assoc, ASSOC_VALUE), CLASS_SUPERCLASS));
}

static void send_special(int i)
{
    oop_t sels = specials[SO_SPECIAL_SELECTORS];
    static const int8_t args[32] = {
        1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1, 1,   /* + - < > <= >= = ~= * / \\ @ bitShift: // bitAnd: bitOr: */
        1, 2, 0, 0, 1, 0, 1, 0, 1, 0, 1, 1, 0, 1, 0, 0,   /* at: at:put: size next nextPut: atEnd == class blockCopy: value value: do: new new: x y */
    };
    send_selector(FIELD(sels, (uint32_t)i), args[i]);
}

/* the arithmetic special selectors' primitives, in bytecode order */
static const int8_t arith_prim[16] = { 1, 2, 3, 4, 5, 6, 7, 8, 9, 10, 11, 18, 17, 12, 14, 15 };

static void jump_if(oop_t want, int32_t offset)
{
    oop_t v = pop();
    if (v == want) ip += offset;
    else if (v != TRUE_OOP && v != FALSE_OOP) {
        push(v);
        send_selector(specials[SO_SEL_MUST_BE_BOOLEAN], 0);
    }
}

static void push_extended(uint8_t b)
{
    int i = b & 63;
    switch (b >> 6) {
    case 0: push(FIELD(rcvr, (uint32_t)i)); break;
    case 1: push(temp(i)); break;
    case 2: push(literal(i)); break;
    default: push(FIELD(literal(i), ASSOC_VALUE)); break;
    }
}

static void store_extended(uint8_t b, oop_t v)
{
    int i = b & 63;
    switch (b >> 6) {
    case 0: SET(rcvr, (uint32_t)i, v); break;
    case 1: set_temp(i, v); break;
    case 2: fatal("store into a literal constant"); break;
    default: SET(literal(i), ASSOC_VALUE, v); break;
    }
}

static void step(void)
{
    if (step_ctx != NIL_OOP && ctx == step_ctx) {
        uint8_t next = om_fetch_byte(method, (uint32_t)ip);
        if (step_any || is_send(next)) {
            if (into_pending && !step_any) {
                into_pending = 0;
                step_ctx = NIL_OOP;
                step_into = 1;
            } else if (sp + 2 < (int32_t)om_pointer_count(ctx)) {
                step_any = 0;
                step_trap();
                return;
            }
        }
    }
    uint8_t b = next_byte();
    bytecodes++;
    if (b < 16)  { push(FIELD(rcvr, b)); return; }
    if (b < 32)  { push(temp(b - 16)); return; }
    if (b < 64)  { push(literal(b - 32)); return; }
    if (b < 96)  { push(FIELD(literal(b - 64), ASSOC_VALUE)); return; }
    if (b < 104) { SET(rcvr, b - 96u, pop()); return; }
    if (b < 112) { set_temp(b - 104, pop()); return; }
    if (b >= 208) {
        int argc = (b - 208) >> 4;
        send_selector(literal(b & 15), argc);
        return;
    }
    if (b >= 176 && b < 192) {
        int i = b - 176;
        if (om_is_int(peek(1)) && primitive(arith_prim[i], 1)) return;
        send_special(i);
        return;
    }
    if (b >= 192 && b < 208) {
        int i = b - 176;
        if (b == 198) { oop_t y = pop(), x = pop(); push(x == y ? TRUE_OOP : FALSE_OOP); return; }
        if (b == 199) { push(class_of(pop())); return; }
        send_special(i);
        return;
    }
    switch (b) {
    case 112: push(rcvr); return;
    case 113: push(TRUE_OOP); return;
    case 114: push(FALSE_OOP); return;
    case 115: push(NIL_OOP); return;
    case 116: push(INT(-1)); return;
    case 117: push(INT(0)); return;
    case 118: push(INT(1)); return;
    case 119: push(INT(2)); return;
    case 120: method_return(rcvr); return;
    case 121: method_return(TRUE_OOP); return;
    case 122: method_return(FALSE_OOP); return;
    case 123: method_return(NIL_OOP); return;
    case 124: method_return(pop()); return;
    case 125: block_return(pop()); return;
    case 128: push_extended(next_byte()); return;
    case 129: store_extended(next_byte(), top()); return;
    case 130: { uint8_t e = next_byte(); store_extended(e, pop()); return; }
    case 131: { uint8_t e = next_byte(); send_selector(literal(e & 31), e >> 5); return; }
    case 132: { uint8_t n = next_byte(), l = next_byte(); send_selector(literal(l), n); return; }
    case 133: { uint8_t e = next_byte(); send_super(literal(e & 31), e >> 5); return; }
    case 134: { uint8_t n = next_byte(), l = next_byte(); send_super(literal(l), n); return; }
    case 135: popn(1); return;
    case 136: push(top()); return;
    case 137: store_registers(); push(ctx); return;
    }
    if (b >= 144 && b < 152) { ip += (b & 7) + 1; return; }
    if (b >= 152 && b < 160) { jump_if(FALSE_OOP, (b & 7) + 1); return; }
    if (b >= 160 && b < 168) { int32_t off = ((b & 7) - 4) * 256; off += next_byte(); ip += off; return; }
    if (b >= 168 && b < 172) { int32_t off = (b & 3) * 256; off += next_byte(); jump_if(TRUE_OOP, off); return; }
    if (b >= 172 && b < 176) { int32_t off = (b & 3) * 256; off += next_byte(); jump_if(FALSE_OOP, off); return; }
    fatal("unknown bytecode");
}

/* ---- running ---------------------------------------------------------------------------- */

static void add_roots(void)
{
    static int added;
    if (added) om_pop_roots(added);
    om_push_root(&ctx);
    om_push_root(&home);
    om_push_root(&method);
    om_push_root(&rcvr);
    om_push_root(&start_context);
    om_push_root(&special_objects);
    om_push_root(&display_form);
    om_push_root(&step_ctx);
    om_push_root(&trap_receiver);
    om_push_root(&trap_selector);
    om_push_root(&discard_ctx);
    om_push_root(&frame_semaphore);
    added = 12;
}

static void reset_registers(void)
{
    for (int i = 0; i < SO_COUNT; i++) specials[i] = FIELD(SPECIAL_OBJECTS, (uint32_t)i);
    flush_cache();
    cache_collections = om_stats().collections;
    bytecodes = 0;
    ctx = home = method = rcvr = start_context = NIL_OOP;
    display_form = NIL_OOP;
    step_ctx = trap_receiver = trap_selector = discard_ctx = NIL_OOP;
    step_any = into_pending = step_into = 0;
    frame_semaphore = NIL_OOP;
    idle = 0;
    add_roots();
}

int interp_resume(oop_t active, oop_t start)
{
    reset_registers();
    start_context = start;
    new_active(active);
    state = RUN_RUNNING;
    return 1;
}

int interp_start(void)
{
    reset_registers();

    /* a context to send from: no method, no sender, a stack of two */
    oop_t receiver = specials[SO_START_RECEIVER], sel = specials[SO_START_SELECTOR];
    oop_t m = lookup(class_of(receiver), sel);
    if (!m) { fatal("the start receiver does not understand the start selector"); return 0; }
    if (METHOD_ARGS(header_of(m)) != 0) { fatal("the start selector takes arguments"); return 0; }
    start_context = om_alloc(specials[SO_CLASS_METHOD_CONTEXT], FMT_POINTERS, CTX_TEMPS + 2);
    if (!start_context) { fatal("out of memory"); return 0; }
    SET(start_context, CTX_METHOD, m);
    SET(start_context, CTX_RECEIVER, receiver);
    SET(start_context, CTX_IP, INT(0));
    SET(start_context, CTX_SP, INT(CTX_TEMPS - 1));
    new_active(start_context);
    push(receiver);
    state = RUN_RUNNING;
    activate(m, 0);
    /* the start method returns to start_context, whose sender is nil:
     * mark it so that its return ends the run (see return_to) */
    return state == RUN_RUNNING;
}

/* Whether the last run ended because the machine was done for the slice
 * (it yielded, or every process waits), not because the budget ran out. */
static int slice_done;
int interp_slice_done(void) { return slice_done; }

int interp_run(uint32_t budget)
{
    yield_requested = 0;
    signal_frame();
    if (idle && state == RUN_RUNNING) {
        /* every process waits, and the slice woke none: nothing ever will */
        fatal("every process is waiting, and nothing will wake one");
        return state;
    }
    while (state == RUN_RUNNING && budget-- && !yield_requested && !idle) {
        step();
        /* back in the start context: the start method has returned */
        if (state == RUN_RUNNING && ctx == start_context) state = RUN_FINISHED;
    }
    slice_done = yield_requested || idle || state != RUN_RUNNING;
    return state;
}

int interp_state(void) { return state; }
uint64_t interp_bytecodes(void) { return bytecodes; }
