/* interp.h — the interpreter: the Blue Book's bytecodes, contexts and
 * primitives (chapters 27–29), over the object memory of om.h.
 *
 * The layouts below are shared with the bootstrap compiler, tools/stc.py,
 * which builds the first image. Keep the two in sync.
 */
#ifndef INTERP_H
#define INTERP_H

#include <stdint.h>
#include "om.h"

/* ---- object layouts (field indices from 0) ------------------------------ */

/* Behavior, ClassDescription, Class; a Metaclass has thisClass at CLASS_NAME */
enum { CLASS_SUPERCLASS = 0, CLASS_METHODS = 1, CLASS_FORMAT = 2, CLASS_INST_VARS = 3,
       CLASS_ORGANIZATION = 4, CLASS_NAME = 5, CLASS_POOL = 6, CLASS_SHARED_POOLS = 7 };

/* A class's format, a SmallInteger: the number of named fields, whether it
 * is indexable, and the kind of its indexed fields (an om.h FMT_). */
#define FORMAT_FIXED(f)     ((f) & 0xFFF)
#define FORMAT_INDEXABLE(f) (((f) >> 12) & 1)
#define FORMAT_KIND(f)      (((f) >> 13) & 3)

/* MethodDictionary: a tally, the Array of methods, then the selectors in
 * its indexed fields; a selector's place is its identity hash modulo the
 * number of selector fields, probing onwards. */
enum { MDICT_TALLY = 0, MDICT_VALUES = 1, MDICT_SELECTORS = 2 };

/* CompiledMethod: field 0 is the header, then the literals, then the
 * bytecodes as bytes. The header is a SmallInteger:
 *   bits 0–9    primitive index (0: none)
 *   bits 10–14  number of arguments
 *   bits 15–20  number of temporaries, arguments included
 *   bit  21     large context
 *   bits 22–29  number of literals
 * A method with a super send has, as its last literal, an Association
 * whose value is the class the method belongs to. */
#define METHOD_PRIMITIVE(h)  ((h) & 0x3FF)
#define METHOD_ARGS(h)       (((h) >> 10) & 0x1F)
#define METHOD_TEMPS(h)      (((h) >> 15) & 0x3F)
#define METHOD_LARGE(h)      (((h) >> 21) & 1)
#define METHOD_LITERALS(h)   (((h) >> 22) & 0xFF)

/* Contexts. A MethodContext's field 3 is its method; a BlockContext's is
 * its argument count, a SmallInteger, which is how the two are told apart
 * (as in the book). Temporaries live in the home context from field 6;
 * the stack follows them. A context's sp is the index of its top field. */
enum { CTX_SENDER = 0, CTX_IP = 1, CTX_SP = 2, CTX_METHOD = 3, CTX_RECEIVER = 5, CTX_TEMPS = 6 };
enum { BLOCK_CALLER = 0, BLOCK_ARG_COUNT = 3, BLOCK_INITIAL_IP = 4, BLOCK_HOME = 5 };
#define SMALL_FRAME 16    /* temporaries + stack, in a small context */
#define LARGE_FRAME 56

enum { ASSOC_KEY = 0, ASSOC_VALUE = 1 };
enum { MESSAGE_SELECTOR = 0, MESSAGE_ARGUMENTS = 1 };
enum { CHAR_VALUE = 0 };
enum { POINT_X = 0, POINT_Y = 1 };
/* Processes (Blue Book chapter 29): Link, Process, LinkedList, Semaphore,
 * ProcessorScheduler. SO_PROCESSOR is the Association of Processor. */
enum { LINK_NEXT = 0, PROC_CONTEXT = 1, PROC_PRIORITY = 2, PROC_LIST = 3 };
enum { LIST_FIRST = 0, LIST_LAST = 1, SEM_EXCESS = 2 };
enum { SCHED_LISTS = 0, SCHED_ACTIVE = 1 };
enum { FORM_BITS = 0, FORM_WIDTH = 1, FORM_HEIGHT = 2 };
/* BitBlt's fields, in the book's order */
enum { BB_DEST = 0, BB_SOURCE, BB_HALFTONE, BB_RULE, BB_DEST_X, BB_DEST_Y, BB_WIDTH, BB_HEIGHT,
       BB_SOURCE_X, BB_SOURCE_Y, BB_CLIP_X, BB_CLIP_Y, BB_CLIP_WIDTH, BB_CLIP_HEIGHT, BB_FIELDS };

/* The special objects Array, the fourth object of every image (oop 8).
 * It is a root of the collector, and through SO_SMALLTALK, the Association
 * of Smalltalk, so are all the globals. */
#define SPECIAL_OBJECTS ((oop_t)8)
enum {
    SO_CLASS_SMALLINTEGER = 0, SO_CLASS_STRING, SO_CLASS_ARRAY, SO_CLASS_METHOD_CONTEXT,
    SO_CLASS_BLOCK_CONTEXT, SO_CLASS_CHARACTER, SO_CLASS_MESSAGE, SO_CLASS_COMPILED_METHOD,
    SO_CLASS_SYMBOL, SO_SEL_DOES_NOT_UNDERSTAND, SO_SEL_CANNOT_RETURN, SO_SEL_MUST_BE_BOOLEAN,
    SO_SPECIAL_SELECTORS, SO_CHARACTER_TABLE, SO_START_RECEIVER, SO_START_SELECTOR,
    SO_SMALLTALK, SO_CLASS_POINT, SO_PROCESSOR, SO_CLASS_FLOAT, SO_COUNT
};

/* ---- running --------------------------------------------------------------- */

enum { RUN_RUNNING = 0, RUN_FINISHED, RUN_QUIT, RUN_HALTED };

/* Load an image (see vm/image.c) into a fresh object memory. Returns 0
 * and says why on the host's output if it is not a valid image. */
int  image_load(const uint8_t *data, uint32_t size, uint32_t heap_words, uint32_t max_objects);

/* Send the image's start selector to its start receiver. */
int  interp_start(void);
/* Run at most `budget` bytecodes; returns a RUN_ state. */
int  interp_run(uint32_t budget);
/* Whether the last run ended with the machine done for the slice, rather
 * than out of budget, perhaps half way through drawing something. */
int  interp_slice_done(void);
int  interp_state(void);
/* Testing: print every message sent, natively, to stderr. */
extern int interp_trace;
uint64_t interp_bytecodes(void);

/* ---- snapshots (vm/snapshot.c) ------------------------------------------- */

typedef struct {
    uint32_t magic, version, fingerprint, checksum;
    om_state_t om;
    oop_t active, start;
} snap_header_t;

extern uint32_t image_fingerprint;     /* of the image loaded (image_load sets it) */
uint32_t image_fingerprint_of(const uint8_t *image, uint32_t size);
snap_header_t *snapshot_header(void);
/* Write the memory, as it is now, through host_snapshot. */
int  snapshot_write(oop_t active, oop_t start);
/* Restoring: the host fills in the header, and copies the table and the
 * heap into om_table_bytes() and om_heap_words(); then the header is
 * checked against what was copied, and the memory against its checksum,
 * and the interpreter goes on from the snapshot's active context. Each
 * answers 0, saying why on the console, if the snapshot will not do. */
int  snapshot_check_header(uint32_t table_bytes, uint32_t heap_bytes);
int  snapshot_restore(void);
/* Go on from a context of a restored memory (snapshot.c calls it). */
int  interp_resume(oop_t active, oop_t start);

#ifdef __wasm__
__attribute__((import_module("env"), import_name("host_snapshot")))
#endif
int host_snapshot(const void *header, uint32_t header_size, const void *table, uint32_t table_size,
                  const void *heap, uint32_t heap_size);
#ifdef __wasm__
__attribute__((import_module("env"), import_name("host_forget")))
#endif
void host_forget(void);

/* The host's files: a flat directory of named Strings of bytes, kept by
 * the host (in the browser, in IndexedDB; natively, in a directory given by
 * --files). Whole files at a time, by one entry point:
 *   FILE_NAMES   the names, each ended by a line feed, into buf (up to
 *                len): answers the length of them all
 *   FILE_SIZE    answers the size of the file name, or -1 if there is none
 *   FILE_READ    its bytes into buf (len of them): answers how many
 *   FILE_WRITE   buf, len bytes, as the file name (made or replaced): 1 or 0
 *   FILE_DELETE  1 or 0
 *   FILE_RENAME  to the name in buf (len bytes): 1 or 0
 *   FILE_EXPORT  give the file to the person, out of the machine (in the
 *                browser, as a download; a page image, .pbm, as a .png): 1 or 0
 *   FILE_PRINT   print the file, a page image (.pbm), on the person's own
 *                printer (in the browser, by its print dialog): 1 or 0 */
enum { FILE_NAMES, FILE_SIZE, FILE_READ, FILE_WRITE, FILE_DELETE, FILE_RENAME, FILE_EXPORT, FILE_PRINT };
#ifdef __wasm__
__attribute__((import_module("env"), import_name("host_file")))
#endif
int32_t host_file(int32_t op, const uint8_t *name, uint32_t name_len, uint8_t *buf, uint32_t len);

/* The host's sound: notes, each a pitch (a MIDI key number, 60 the middle
 * C), a velocity (1 to 127), a time on the machine's millisecond clock
 * (clock_ms) at which it begins, and a length in milliseconds. A note
 * whose time has passed begins at once. Natively there is no sound: the
 * notes are written to the console, for the tests.
 *   SOUND_NOTE     schedule a note: 1, or 0 if the host has no sound
 *   SOUND_SILENCE  stop every note, sounding or scheduled: 1 or 0 */
enum { SOUND_NOTE, SOUND_SILENCE };
#ifdef __wasm__
__attribute__((import_module("env"), import_name("host_sound")))
#endif
int32_t host_sound(int32_t op, int32_t pitch, int32_t velocity, int32_t at_ms, int32_t length_ms);

/* The host's console: Transcript output, and the interpreter's own
 * complaints. host/native.c writes it to stdout; the browser to the console. */
#ifdef __wasm__
__attribute__((import_module("env"), import_name("host_write")))
#endif
void host_write(const char *s, uint32_t n);

#endif
