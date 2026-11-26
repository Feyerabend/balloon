# Balloon

A Smalltalk-80 of your own, and a Star-like desktop, in a browser tab.

Balloon is a reconstruction in the spirit of the systems built at Xerox PARC
around 1980: the Smalltalk-80 environment, and the Star office workstation
with its desktop of documents and folders. A small virtual machine in C,
compiled to WebAssembly, follows the Blue Book (Goldberg & Robson,
*Smalltalk-80: The Language and its Implementation*, 1983); everything
above it is to be written in Smalltalk.

The name is from the cover of *Byte*'s Smalltalk issue, August 1981: a
balloon leaving its island. [docs/HISTORY.md](docs/HISTORY.md) tells the
history and sets out, part by part, where Balloon follows the originals,
where it differs, and why.

It is a sibling of [Lantern](https://github.com/Feyerabend/lantern), a Lisp
Machine in a browser tab, and is built the same way.

Balloon is not affiliated with Xerox or PARC and contains none of their code,
images, fonts or artwork.

## Status

M3: Smalltalk compiles itself. A first image, built from `st/kernel` by a
bootstrap compiler in Python, holds a compiler written in Smalltalk; at
boot it compiles all of the image's methods again, itself included, checks
that every one is the same as the bootstrap compiler's, byte for byte, and
the image runs on them from then on. Integers go past SmallInteger into
LargeIntegers (`100 factorial`). It runs natively and in the browser,
where the Transcript goes to the console. Below: the Blue Book's bytecode
interpreter; the object memory, with the book's object table and 32-bit
pointers, a mark-compact collector and `become:`; BitBlt with all sixteen
rules; and the Display, which still shows a placeholder desktop until
Smalltalk draws on it (M4).

![M0: a gray desktop and a window, drawn with BitBlt](docs/m0.png)

## Try it

```
make            # build the browser version into build/web/
make test       # native checks; writes build/shot.png
make run        # run the kernel image natively
make stress     # the object memory, collecting at every allocation
make serve      # http://localhost:8743/
```

Or open `build/web/balloon.html`: the whole machine in one file. Its
Transcript is in the browser's console.

Needs clang with the WebAssembly target and `wasm-ld` (on macOS:
`brew install llvm lld`), and Python 3 for the build tools.

## Layout

| Directory | Holds |
|-----------|-------|
| `vm/`     | the virtual machine, in C: object memory, interpreter, image loader, BitBlt, Display |
| `host/`   | the browser page and `host.js` |
| `st/`     | the Smalltalk sources, in layers: kernel (now), graphics, mvc, star (to come) |
| `tests/`  | native checks, and Smalltalk expressions with their expected values |
| `tools/`  | build tools: the bootstrap compiler `stc.py`, the single-file page, PNG output |
