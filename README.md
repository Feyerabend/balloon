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

M1: the build, the Display (a 1-bit Form), BitBlt with all sixteen
combination rules, tested against a model of the book's definition, a
placeholder desktop with a window to drag, and the object memory: the Blue
Book's object table with 32-bit pointers, a mark-compact collector and
`become:`. Next is the interpreter. See [PLAN.md](PLAN.md) for
the way from here to the `smalltalk` and `star` editions.

![M0: a gray desktop and a window, drawn with BitBlt](docs/m0.png)

## Try it

```
make            # build the browser version into build/web/
make test       # native checks; writes build/shot.png
make stress     # the object memory, collecting at every allocation
make serve      # http://localhost:8743/
```

Or open `build/web/balloon.html`: the whole machine in one file.

Needs clang with the WebAssembly target and `wasm-ld` (on macOS:
`brew install llvm lld`), and Python 3 for the build tools.

## Layout

| Directory | Holds |
|-----------|-------|
| `vm/`     | the virtual machine, in C: Display, BitBlt, object memory, and (to come) the interpreter |
| `host/`   | the browser page and `host.js` |
| `st/`     | the Smalltalk sources, in layers: kernel, graphics, mvc, star |
| `tests/`  | native checks |
| `tools/`  | build tools: the single-file page, PNG output, (to come) the bootstrap compiler |
