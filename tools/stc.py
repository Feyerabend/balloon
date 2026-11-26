"""stc.py — the bootstrap compiler: Smalltalk source to a first image.

    python3 -I tools/stc.py -o out.image --start Class:selector [--eval cases.txt] files.st...

Reads class definitions and methods in the Blue Book's chunk format,
compiles every method to the Blue Book's bytecodes, and writes all the
objects (classes and metaclasses, method dictionaries, symbols, the
character table, the globals) as an image for vm/image.c. The image starts
by sending `selector` to the class `Class`.

With --eval, each line `expression ==> expected` of the file becomes a
class-side method doItN of a class DoIt, and DoIt class>>run hands them all
to TestRunner (tests/st/TestRunner.st), which checks each result's
printString. The image then starts with DoIt run.

This compiler exists only to make the first image. From M3 on, the
compiler written in Smalltalk compiles itself and everything else.
The layouts here must match vm/interp.h and vm/om.h.
"""
import struct
import sys

FMT_POINTERS, FMT_WORDS, FMT_BYTES, FMT_METHOD = 0, 1, 2, 3
SMALLINT_MIN, SMALLINT_MAX = -(1 << 30), (1 << 30) - 1
CTX_TEMPS, SMALL_FRAME, LARGE_FRAME = 6, 16, 56

SPECIAL_SELECTORS = [
    "+", "-", "<", ">", "<=", ">=", "=", "~=", "*", "/", "\\\\", "@", "bitShift:", "//", "bitAnd:", "bitOr:",
    "at:", "at:put:", "size", "next", "nextPut:", "atEnd", "==", "class", "blockCopy:", "value", "value:",
    "do:", "new", "new:", "x", "y",
]


class CompileError(Exception):
    pass


def string_hash(data):
    """String>>stringHash, for the bytes of a String or Symbol."""
    h = len(data)
    for b in data[:8]:
        h = (h & 0x7FFFFF) * 31 + b         # stays a SmallInteger
    return h


def num_args(selector):
    if selector[0].isalpha() or selector[0] == "_":
        return selector.count(":")
    return 1


# ---- the object graph -----------------------------------------------------------

class Obj:
    """An object of the image. Fields hold Obj or int (a SmallInteger)."""
    __slots__ = ("index", "format", "cls", "fields", "data")

    def __init__(self, index, fmt, cls, fields=None, data=b""):
        self.index, self.format, self.cls = index, fmt, cls
        self.fields = fields if fields is not None else []
        self.data = data

    @property
    def oop(self):
        return 2 * (self.index + 1)


class Image:
    def __init__(self):
        self.objects = []

    def new(self, fmt, cls, fields=None, data=b""):
        o = Obj(len(self.objects), fmt, cls, fields, data)
        self.objects.append(o)
        return o

    def write(self, path):
        def ref(v):
            if isinstance(v, int):
                if not SMALLINT_MIN <= v <= SMALLINT_MAX:
                    raise CompileError(f"{v} does not fit in a SmallInteger")
                return ((v << 1) | 1) & 0xFFFFFFFF
            return v.oop

        out = bytearray(b"BLN0")
        out += struct.pack("<II", 1, len(self.objects))
        for o in self.objects:
            if o.cls is None:
                raise CompileError(f"object {o.index} has no class")
            if o.format == FMT_POINTERS:
                out += struct.pack("<IIII", o.format, ref(o.cls), len(o.fields), 0)
                out += struct.pack(f"<{len(o.fields)}I", *[ref(f) for f in o.fields])
            elif o.format == FMT_WORDS:
                out += struct.pack("<IIII", o.format, ref(o.cls), len(o.fields), 0)
                raw = struct.pack(f"<{len(o.fields)}H", *o.fields)
                out += raw + b"\0" * (-len(raw) % 4)
            elif o.format == FMT_BYTES:
                out += struct.pack("<IIII", o.format, ref(o.cls), len(o.data), 0)
                out += o.data + b"\0" * (-len(o.data) % 4)
            else:
                out += struct.pack("<IIII", o.format, ref(o.cls), len(o.data), len(o.fields))
                out += struct.pack(f"<{len(o.fields)}I", *[ref(f) for f in o.fields])
                out += o.data + b"\0" * (-len(o.data) % 4)
        with open(path, "wb") as f:
            f.write(out)
        return len(out)


# ---- reading chunks ------------------------------------------------------------------

def chunks(text):
    """Split on '!', with '!!' standing for one '!'. Yields stripped chunks."""
    buf, i = [], 0
    while i < len(text):
        c = text[i]
        if c == "!":
            if text[i + 1:i + 2] == "!":
                buf.append("!")
                i += 2
                continue
            yield "".join(buf).strip()
            buf = []
        else:
            buf.append(c)
        i += 1
    rest = "".join(buf).strip()
    if rest:
        yield rest


# ---- the lexer ---------------------------------------------------------------------

BINARY_CHARS = set("+-*/\\<>=~@%&?,|")


class Token:
    __slots__ = ("kind", "value", "start", "end")

    def __init__(self, kind, value, start, end):
        self.kind, self.value, self.start, self.end = kind, value, start, end

    def __repr__(self):
        return f"{self.kind}:{self.value!r}"


def lex(src):
    toks, i, n = [], 0, len(src)
    while True:
        while i < n and (src[i].isspace() or src[i] == '"'):
            if src[i] == '"':
                j = src.find('"', i + 1)
                if j < 0:
                    raise CompileError("unterminated comment")
                i = j + 1
            else:
                i += 1
        if i >= n:
            toks.append(Token("eof", None, i, i))
            return toks
        c, start = src[i], i
        if c.isalpha() or c == "_":
            j = i
            while j < n and (src[j].isalnum() or src[j] == "_"):
                j += 1
            if j < n and src[j] == ":" and src[j + 1:j + 2] != "=":
                toks.append(Token("keyword", src[i:j + 1], start, j + 1))
                i = j + 1
            else:
                toks.append(Token("ident", src[i:j], start, j))
                i = j
        elif c.isdigit():
            j = i
            while j < n and src[j].isdigit():
                j += 1
            if j < n and src[j] == "r":
                radix = int(src[i:j])
                k = j + 1
                neg = k < n and src[k] == "-"
                if neg:
                    k += 1
                m = k
                while m < n and (src[m].isdigit() or src[m].isupper()):
                    m += 1
                value = int(src[k:m], radix) * (-1 if neg else 1)
                j = m
            else:
                value = int(src[i:j])
                if j + 1 < n and src[j] == "." and src[j + 1].isdigit():
                    # a Float: digits, a point, digits, and perhaps e and an exponent
                    j += 1
                    while j < n and src[j].isdigit():
                        j += 1
                    if j < n and src[j] == "e":
                        k = j + 1 + (src[j + 1:j + 2] == "-")
                        if k < n and src[k].isdigit():
                            j = k
                            while j < n and src[j].isdigit():
                                j += 1
                    toks.append(Token("float", float(src[i:j]), start, j))
                    i = j
                    continue
            toks.append(Token("number", value, start, j))
            i = j
        elif c == "'":
            j, s = i + 1, []
            while True:
                if j >= n:
                    raise CompileError("unterminated string")
                if src[j] == "'":
                    if src[j + 1:j + 2] == "'":
                        s.append("'")
                        j += 2
                        continue
                    break
                s.append(src[j])
                j += 1
            toks.append(Token("string", "".join(s), start, j + 1))
            i = j + 1
        elif c == "$":
            if i + 1 >= n:
                raise CompileError("$ at the end")
            toks.append(Token("char", src[i + 1], start, i + 2))
            i += 2
        elif c == "#":
            if src[i + 1:i + 2] == "(":
                toks.append(Token("#(", None, start, i + 2))
                i += 2
            elif src[i + 1:i + 2] == "'":
                t = lex(src[i + 1:])[0]
                toks.append(Token("symbol", t.value, start, i + 1 + t.end))
                i = i + 1 + t.end
            elif i + 1 < n and (src[i + 1].isalpha() or src[i + 1] == "_"):
                j = i + 1
                while j < n and (src[j].isalnum() or src[j] in "_:"):
                    j += 1
                toks.append(Token("symbol", src[i + 1:j], start, j))
                i = j
            elif i + 1 < n and src[i + 1] in BINARY_CHARS:
                j = i + 1
                while j < n and src[j] in BINARY_CHARS:
                    j += 1
                toks.append(Token("symbol", src[i + 1:j], start, j))
                i = j
            else:
                raise CompileError("bad #")
        elif c == ":" and src[i + 1:i + 2] == "=":
            toks.append(Token("assign", ":=", start, i + 2))
            i += 2
        elif c in "^.;()[]:":
            toks.append(Token(c, c, start, i + 1))
            i += 1
        elif c in BINARY_CHARS:
            j = i + 1
            while j < n and src[j] in BINARY_CHARS and src[j] != "-":
                j += 1
            toks.append(Token("binary", src[i:j], start, j))
            i = j
        else:
            raise CompileError(f"unexpected character {c!r}")


# ---- the parser ---------------------------------------------------------------------

class Node:
    def __init__(self, kind, **kw):
        self.kind = kind
        self.__dict__.update(kw)


class Parser:
    def __init__(self, src):
        self.toks = lex(src)
        self.i = 0

    def peek(self, k=0):
        return self.toks[min(self.i + k, len(self.toks) - 1)]

    def take(self):
        t = self.toks[self.i]
        self.i += 1
        return t

    def expect(self, kind, value=None):
        t = self.take()
        if t.kind != kind or (value is not None and t.value != value):
            raise CompileError(f"expected {value or kind}, found {t.value!r}")
        return t

    def at_bar(self):
        t = self.peek()
        return t.kind == "binary" and t.value in ("|", "||")

    def take_bar(self):
        t = self.peek()
        if t.value == "||":
            t.value = "|"     # the second of the two bars stays
            return
        self.take()

    def method(self):
        t = self.take()
        if t.kind == "ident":
            sel, args = t.value, []
        elif t.kind == "binary":
            sel, args = t.value, [self.expect("ident").value]
        elif t.kind == "keyword":
            sel, args = t.value, [self.expect("ident").value]
            while self.peek().kind == "keyword":
                sel += self.take().value
                args.append(self.expect("ident").value)
        else:
            raise CompileError("expected a message pattern")
        temps, prim = [], 0
        for _ in range(2):
            if self.at_bar():
                temps += self.temporaries()
            elif self.peek().kind == "binary" and self.peek().value == "<" and self.peek(1).value == "primitive:":
                self.take()
                self.take()
                prim = self.expect("number").value
                self.expect("binary", ">")
        body = self.statements()
        if self.peek().kind != "eof":
            raise CompileError(f"unexpected {self.peek().value!r}")
        return Node("method", selector=sel, args=args, temps=temps, primitive=prim, body=body)

    def doit(self):
        temps = self.temporaries() if self.at_bar() else []
        body = self.statements()
        if self.peek().kind != "eof":
            raise CompileError(f"unexpected {self.peek().value!r}")
        return temps, body

    def temporaries(self):
        self.take_bar()
        names = []
        while self.peek().kind == "ident":
            names.append(self.take().value)
        if not self.at_bar():
            raise CompileError("expected | after temporaries")
        self.take_bar()
        return names

    def statements(self):
        stmts = []
        while self.peek().kind not in ("eof", "]"):
            if self.peek().kind == "^":
                self.take()
                stmts.append(Node("return", value=self.expression()))
            else:
                stmts.append(self.expression())
            if self.peek().kind == ".":
                while self.peek().kind == ".":
                    self.take()
            else:
                break
        return stmts

    def expression(self):
        if self.peek().kind == "ident" and self.peek(1).kind == "assign":
            name = self.take().value
            self.take()
            return Node("assign", name=name, value=self.expression())
        e = self.keyword_expr()
        if self.peek().kind != ";":
            return e
        if e.kind != "send":
            raise CompileError("a cascade needs a message")
        parts = [(e.selector, e.args)]
        while self.peek().kind == ";":
            self.take()
            parts.append(self.cascade_part())
        return Node("cascade", receiver=e.receiver, parts=parts)

    def cascade_part(self):
        t = self.peek()
        if t.kind == "ident":
            return self.take().value, []
        if t.kind == "binary":
            self.take()
            return t.value, [self.unary_expr()]
        if t.kind == "keyword":
            sel, args = "", []
            while self.peek().kind == "keyword":
                sel += self.take().value
                args.append(self.binary_expr())
            return sel, args
        raise CompileError("expected a message after ;")

    def keyword_expr(self):
        r = self.binary_expr()
        if self.peek().kind != "keyword":
            return r
        sel, args = "", []
        while self.peek().kind == "keyword":
            sel += self.take().value
            args.append(self.binary_expr())
        return Node("send", receiver=r, selector=sel, args=args)

    def binary_expr(self):
        r = self.unary_expr()
        while self.peek().kind == "binary":
            op = self.take().value
            r = Node("send", receiver=r, selector=op, args=[self.unary_expr()])
        return r

    def unary_expr(self):
        r = self.primary()
        while self.peek().kind == "ident" and self.peek(1).kind != "assign":
            r = Node("send", receiver=r, selector=self.take().value, args=[])
        return r

    def primary(self):
        t = self.peek()
        if t.kind == "ident":
            self.take()
            return Node("var", name=t.value)
        if t.kind in ("number", "float", "string", "char", "symbol"):
            self.take()
            return Node("literal", value=(t.kind, t.value))
        if t.kind == "binary" and t.value == "-" and self.peek(1).kind in ("number", "float") and self.peek(1).start == t.end:
            self.take()
            n = self.take()
            return Node("literal", value=(n.kind, -n.value))
        if t.kind == "#(":
            self.take()
            return Node("literal", value=("array", self.literal_array()))
        if t.kind == "(":
            self.take()
            e = self.expression()
            self.expect(")")
            return e
        if t.kind == "[":
            return self.block()
        raise CompileError(f"unexpected {t.value!r}")

    def literal_array(self):
        items = []
        while True:
            t = self.take()
            if t.kind == ")":
                return tuple(items)
            if t.kind in ("number", "float", "string", "char", "symbol"):
                items.append((t.kind, t.value))
            elif t.kind == "binary" and t.value == "-" and self.peek().kind in ("number", "float") and self.peek().start == t.end:
                n = self.take()
                items.append((n.kind, -n.value))
            elif t.kind in ("#(", "("):
                items.append(("array", self.literal_array()))
            elif t.kind == "ident" and t.value in ("true", "false", "nil"):
                items.append((t.value, None))
            elif t.kind in ("ident", "binary"):
                items.append(("symbol", t.value))
            elif t.kind == "keyword":
                s = t.value
                while self.peek().kind == "keyword" and self.peek().start == t.end:
                    t = self.take()
                    s += t.value
                items.append(("symbol", s))
            else:
                raise CompileError(f"unexpected {t.value!r} in a literal array")

    def block(self):
        self.expect("[")
        params = []
        while self.peek().kind == ":":
            self.take()
            params.append(self.expect("ident").value)
        if params:
            if self.at_bar():
                self.take_bar()
            elif self.peek().kind != "]":
                raise CompileError("expected | after block arguments")
        temps = self.temporaries() if self.at_bar() else []
        body = self.statements()
        self.expect("]")
        return Node("block", params=params, temps=temps, body=body)


# ---- the code generator ---------------------------------------------------------------

INLINED = {"ifTrue:", "ifFalse:", "ifTrue:ifFalse:", "ifFalse:ifTrue:", "and:", "or:",
           "whileTrue:", "whileFalse:", "whileTrue", "whileFalse"}


def plain_block(node, nparams=0):
    return node.kind == "block" and len(node.params) == nparams


class MethodCompiler:
    def __init__(self, builder, cls, meta):
        self.b = builder
        self.cls = cls          # the ClassInfo the method belongs to
        self.meta = meta        # compiled for the class side
        self.code = bytearray()
        self.literals = []
        self.literal_index = {}
        self.temps = []
        self.scopes = []
        self.depth = self.max_depth = 0
        self.block_max = 0
        self.uses_super = False

    # -- literals and variables

    def literal(self, kind, value, share=True):
        key = (kind, value)
        if share and key in self.literal_index:
            return self.literal_index[key]
        self.literals.append(key)
        k = len(self.literals) - 1
        if share:
            self.literal_index[key] = k
        if k > 62:
            raise CompileError("too many literals")
        return k

    def declare(self, name):
        if name in self.scopes[-1]:
            raise CompileError(f"{name} declared twice")
        if len(self.temps) >= 63:
            raise CompileError("too many temporaries")
        self.temps.append(name)
        self.scopes[-1][name] = len(self.temps) - 1
        return len(self.temps) - 1

    def resolve(self, name):
        for scope in reversed(self.scopes):
            if name in scope:
                return ("temp", scope[name])
        ivars = self.b.instance_variables(self.cls, self.meta)
        if name in ivars:
            return ("ivar", ivars.index(name))
        assoc = self.b.class_variable(self.cls, name)
        if assoc is not None:
            return ("assoc", self.literal("assoc", id(assoc)), assoc)
        assoc = self.b.global_assoc(name)
        if assoc is not None:
            return ("assoc", self.literal("assoc", id(assoc)), assoc)
        raise CompileError(f"undeclared variable {name}")

    # -- emitting

    def emit(self, *bs, delta=0):
        self.code += bytes(bs)
        self.depth += delta
        self.max_depth = max(self.max_depth, self.depth)

    def push_var(self, name):
        if name == "self" or name == "super":
            return self.emit(112, delta=1)
        if name == "true":
            return self.emit(113, delta=1)
        if name == "false":
            return self.emit(114, delta=1)
        if name == "nil":
            return self.emit(115, delta=1)
        if name == "thisContext":
            return self.emit(137, delta=1)
        r = self.resolve(name)
        if r[0] == "temp":
            i = r[1]
            return self.emit(16 + i, delta=1) if i < 16 else self.emit(128, 64 | i, delta=1)
        if r[0] == "ivar":
            i = r[1]
            return self.emit(i, delta=1) if i < 16 else self.emit(128, i, delta=1)
        k = r[1]
        return self.emit(64 + k, delta=1) if k < 32 else self.emit(128, 192 | k, delta=1)

    def store_var(self, name, pop):
        if name in ("self", "super", "true", "false", "nil", "thisContext"):
            raise CompileError(f"cannot store into {name}")
        r = self.resolve(name)
        kind, i = r[0], r[1]
        if i > 63:
            raise CompileError("variable index too large")
        if pop:
            if kind == "temp" and i < 8:
                return self.emit(104 + i, delta=-1)
            if kind == "ivar" and i < 8:
                return self.emit(96 + i, delta=-1)
            return self.emit(130, {"ivar": 0, "temp": 64, "assoc": 192}[kind] | i, delta=-1)
        return self.emit(129, {"ivar": 0, "temp": 64, "assoc": 192}[kind] | i)

    def push_literal(self, lit):
        kind, value = lit
        if kind == "number" and -1 <= value <= 2:
            return self.emit(117 + value if value >= 0 else 116, delta=1)
        if kind in ("true", "false", "nil"):
            return self.push_var(kind)
        k = self.literal(kind, value, share=kind not in ("string", "array"))
        return self.emit(32 + k, delta=1) if k < 32 else self.emit(128, 128 | k, delta=1)

    def send(self, selector, nargs, to_super=False):
        if num_args(selector) != nargs:
            raise CompileError(f"{selector} takes {num_args(selector)} arguments")
        delta = -nargs
        if not to_super and selector in SPECIAL_SELECTORS:
            i = SPECIAL_SELECTORS.index(selector)
            return self.emit(176 + i, delta=delta)
        k = self.literal("symbol", selector)
        if to_super:
            self.uses_super = True
            if nargs < 8 and k < 32:
                return self.emit(133, (nargs << 5) | k, delta=delta)
            return self.emit(134, nargs, k, delta=delta)
        if k < 16 and nargs <= 2:
            return self.emit(208 + 16 * nargs + k, delta=delta)
        if nargs < 8 and k < 32:
            return self.emit(131, (nargs << 5) | k, delta=delta)
        return self.emit(132, nargs, k, delta=delta)

    def jump(self, kind):
        """A forward jump, patched later: kind is 'always', 'true' or 'false'."""
        pos = len(self.code)
        self.emit(0, 0, delta=0 if kind == "always" else -1)
        return (pos, kind)

    def land(self, j):
        pos, kind = j
        off = len(self.code) - (pos + 2)
        if kind == "always":
            if off > 1023:
                raise CompileError("jump too long")
            self.code[pos] = 160 + (off >> 8) + 4
        else:
            if off > 1023:
                raise CompileError("jump too long")
            self.code[pos] = (168 if kind == "true" else 172) + (off >> 8)
        self.code[pos + 1] = off & 0xFF

    def jump_back(self, target):
        off = target - (len(self.code) + 2)
        if off < -1024:
            raise CompileError("loop too long")
        self.emit(160 + (off >> 8) + 4, off & 0xFF)

    # -- expressions

    def expr(self, n):
        k = n.kind
        if k == "var":
            self.push_var(n.name)
        elif k == "literal":
            self.push_literal(n.value)
        elif k == "assign":
            self.expr(n.value)
            self.store_var(n.name, pop=False)
        elif k == "send":
            if n.selector in INLINED and self.inline(n):
                return
            to_super = n.receiver.kind == "var" and n.receiver.name == "super"
            self.expr(n.receiver)
            for a in n.args:
                self.expr(a)
            self.send(n.selector, len(n.args), to_super)
        elif k == "cascade":
            self.expr(n.receiver)
            for i, (sel, args) in enumerate(n.parts):
                if i < len(n.parts) - 1:
                    self.emit(136, delta=1)
                for a in args:
                    self.expr(a)
                self.send(sel, len(args))
                if i < len(n.parts) - 1:
                    self.emit(135, delta=-1)
        elif k == "block":
            self.block(n)
        elif k == "return":
            self.ret(n.value)
        else:
            raise CompileError(f"cannot compile {k}")

    def effect(self, n):
        if n.kind == "assign":
            self.expr(n.value)
            self.store_var(n.name, pop=True)
        elif n.kind == "return":
            self.ret(n.value)
        else:
            self.expr(n)
            self.emit(135, delta=-1)

    def ret(self, value):
        # 120–123 return from the home context's sender, from a block too
        if value.kind == "var" and value.name in ("self", "true", "false", "nil"):
            self.emit(120 + ("self", "true", "false", "nil").index(value.name))
        else:
            self.expr(value)
            self.emit(124, delta=-1)
        self.depth += 1     # as if a value were left, for the code that follows

    def body_value(self, stmts):
        """The statements of an inlined block, leaving the last one's value."""
        if not stmts:
            return self.emit(115, delta=1)
        for s in stmts[:-1]:
            self.effect(s)
        self.expr(stmts[-1])

    def inline_body(self, blk):
        self.scopes.append({})
        for t in blk.temps:
            self.declare(t)
        self.body_value(blk.body)
        self.scopes.pop()

    def inline(self, n):
        sel, args = n.selector, n.args
        if sel in ("ifTrue:", "ifFalse:", "and:", "or:") and plain_block(args[0]):
            self.expr(n.receiver)
            base = self.depth - 1
            j = self.jump("false" if sel in ("ifTrue:", "and:") else "true")
            self.inline_body(args[0])
            done = self.jump("always")
            self.land(j)
            self.depth = base
            const = {"ifTrue:": 115, "ifFalse:": 115, "and:": 114, "or:": 113}[sel]
            self.emit(const, delta=1)
            self.land(done)
            return True
        if sel in ("ifTrue:ifFalse:", "ifFalse:ifTrue:") and plain_block(args[0]) and plain_block(args[1]):
            self.expr(n.receiver)
            base = self.depth - 1
            j = self.jump("false" if sel == "ifTrue:ifFalse:" else "true")
            self.inline_body(args[0])
            done = self.jump("always")
            self.land(j)
            self.depth = base
            self.inline_body(args[1])
            self.land(done)
            return True
        if sel in ("whileTrue:", "whileFalse:", "whileTrue", "whileFalse") and plain_block(n.receiver) \
                and (not args or plain_block(args[0])):
            base = self.depth
            top = len(self.code)
            self.inline_body(n.receiver)
            j = self.jump("false" if sel.startswith("whileTrue") else "true")
            if args:
                self.inline_body(args[0])
                self.emit(135, delta=-1)
            self.jump_back(top)
            self.land(j)
            self.depth = base
            self.emit(115, delta=1)
            return True
        return False

    def block(self, n):
        self.emit(137, delta=1)
        self.push_literal(("number", len(n.params)))
        self.send("blockCopy:", 1)
        j = self.jump("always")
        saved_depth, saved_max = self.depth, self.max_depth
        self.depth = self.max_depth = len(n.params)
        self.scopes.append({"<block>": True})
        indices = [self.declare(p) for p in n.params]
        for t in n.temps:
            self.declare(t)
        for i in reversed(indices):
            if i < 8:
                self.emit(104 + i, delta=-1)
            else:
                self.emit(130, 64 | i, delta=-1)
        stmts = n.body
        if not stmts:
            self.emit(115, delta=1)
            self.emit(125, delta=-1)
        else:
            for s in stmts[:-1]:
                self.effect(s)
            last = stmts[-1]
            if last.kind == "return":
                self.ret(last.value)
            else:
                self.expr(last)
                self.emit(125, delta=-1)
        self.scopes.pop()
        self.block_max = max(self.block_max, self.max_depth)
        self.depth, self.max_depth = saved_depth, saved_max
        self.land(j)

    # -- methods

    def compile(self, node, doit_temps=None, doit=False):
        self.scopes.append({})
        for a in node.args:
            self.declare(a)
        for t in node.temps:
            self.declare(t)
        stmts = node.body
        if doit:
            for s in stmts[:-1]:
                self.effect(s)
            if stmts and stmts[-1].kind != "return":
                self.expr(stmts[-1])
                self.emit(124, delta=-1)
            elif stmts:
                self.effect(stmts[-1])
            else:
                self.emit(123)
        else:
            for s in stmts:
                self.effect(s)
            if not stmts or stmts[-1].kind != "return":
                self.emit(120)
        return self.finish(node.selector, len(node.args), node.primitive)

    def finish(self, selector, nargs, prim):
        if self.uses_super:
            self.literals.append(("super", None))
        frame = max(len(self.temps) + self.max_depth, self.block_max)
        if frame > LARGE_FRAME:
            raise CompileError("method too deep")
        large = 1 if frame > SMALL_FRAME else 0
        if prim > 1023:
            raise CompileError("primitive index too large")
        header = prim | (nargs << 10) | (len(self.temps) << 15) | (large << 21) | (len(self.literals) << 22)
        return header, self.literals, bytes(self.code)


# ---- the builder -------------------------------------------------------------------------

class ClassInfo:
    def __init__(self, name, superclass, kind, ivars, cvars, category):
        self.name, self.superclass, self.kind = name, superclass, kind
        self.ivars, self.cvars, self.category = ivars, cvars, category
        self.class_ivars = []
        self.methods = {}          # selector -> source, instance side
        self.class_methods = {}
        self.protocols = {}        # selector -> protocol, from methodsFor:
        self.class_protocols = {}
        self.obj = self.meta = None
        self.pool = {}             # class variable -> Association Obj


class Builder:
    def __init__(self):
        self.img = Image()
        self.classes = {}
        self.order = []
        self.symbols = {}
        self.globals = {}          # name -> Association Obj
        self.global_inits = []     # (name, class name or None)
        self.assoc_by_id = {}

    # -- reading sources

    def read(self, path):
        with open(path, encoding="utf-8") as f:
            text = f.read()
        it = chunks(text)
        for chunk in it:
            if not chunk or lex(chunk)[0].kind == "eof":     # empty, or only a comment
                continue
            words = chunk.split()
            is_header = (len(words) >= 3 and words[1] == "methodsFor:") or \
                        (len(words) >= 4 and words[1] == "class" and words[2] == "methodsFor:")
            if is_header:
                self.read_methods(chunk, it, path)
            elif "subclass:" in chunk or "Subclass:" in chunk:
                self.define_class(chunk)
            elif len(words) >= 3 and words[1] == "class" and words[2] == "instanceVariableNames:":
                info = self.classes[words[0]]
                info.class_ivars = chunk.split("'")[1].split()
            elif chunk.startswith("Smalltalk at: #"):
                p = Parser(chunk)
                p.take()
                p.take()
                name = p.take().value
                p.expect("keyword", "put:")
                rest = chunk[chunk.index("put:") + 4:].strip()
                if rest == "nil":
                    self.global_inits.append((name, None))
                elif rest.endswith(" new"):
                    self.global_inits.append((name, rest[:-4].strip()))
                else:
                    raise CompileError(f"{path}: cannot evaluate {chunk!r} at bootstrap")
            else:
                raise CompileError(f"{path}: cannot evaluate {chunk[:60]!r} at bootstrap")

    def read_methods(self, header, it, path):
        words = header.split()
        cname, meta = words[0], words[1] == "class"
        if cname not in self.classes:
            raise CompileError(f"{path}: methods for unknown class {cname}")
        info = self.classes[cname]
        target = info.class_methods if meta else info.methods
        protocols = info.class_protocols if meta else info.protocols
        protocol = header.split("'")[1] if header.count("'") >= 2 else "as yet unclassified"
        for chunk in it:
            if not chunk:
                return
            sel = Parser(chunk).method().selector
            target[sel] = (chunk, path)
            protocols[sel] = protocol

    def define_class(self, chunk):
        p = Parser(chunk)
        sup = p.take().value
        kw = p.take().value
        name = p.expect("symbol").value
        fields = {}
        while p.peek().kind == "keyword":
            key = p.take().value
            fields[key] = p.expect("string").value
        kind = {"subclass:": "pointers", "variableSubclass:": "variable",
                "variableByteSubclass:": "bytes", "variableWordSubclass:": "words"}.get(kw)
        if kind is None:
            raise CompileError(f"unknown class definition {kw}")
        if sup != "nil" and sup not in self.classes:
            raise CompileError(f"{name}: superclass {sup} is not defined")
        info = ClassInfo(name, None if sup == "nil" else sup, kind,
                         fields.get("instanceVariableNames:", "").split(),
                         fields.get("classVariableNames:", "").split(),
                         fields.get("category:", ""))
        if name in self.classes:
            raise CompileError(f"{name} defined twice")
        self.classes[name] = info
        self.order.append(name)

    # -- classes and variables

    def all_ivars(self, name):
        info = self.classes[name]
        inherited = self.all_ivars(info.superclass) if info.superclass else []
        return inherited + info.ivars

    def all_class_ivars(self, name):
        info = self.classes[name]
        inherited = self.all_class_ivars(info.superclass) if info.superclass else self.all_ivars("Class")
        return inherited + info.class_ivars

    def instance_variables(self, info, meta):
        return self.all_class_ivars(info.name) if meta else self.all_ivars(info.name)

    def class_variable(self, info, name):
        c = info
        while c is not None:
            if name in c.pool:
                return c.pool[name]
            c = self.classes[c.superclass] if c.superclass else None
        return None

    def global_assoc(self, name):
        return self.globals.get(name)

    def format_of(self, name):
        info = self.classes[name]
        fixed = len(self.all_ivars(name))
        kind = info.kind
        c = info
        while kind == "pointers" and c.superclass:
            c = self.classes[c.superclass]
            if c.kind != "pointers":
                kind = c.kind
                break
        if name == "CompiledMethod":
            return (1 << 12) | (FMT_METHOD << 13)
        if kind == "pointers":
            return fixed
        if kind == "variable":
            return fixed | (1 << 12)
        if fixed:
            raise CompileError(f"{name}: byte and word classes cannot have named fields")
        return (1 << 12) | ((FMT_BYTES if kind == "bytes" else FMT_WORDS) << 13)

    def meta_format(self, name):
        return len(self.all_class_ivars(name))

    # -- objects

    def symbol(self, s):
        if s not in self.symbols:
            self.symbols[s] = self.img.new(FMT_BYTES, self.classes["Symbol"].obj, data=s.encode("latin-1"))
        return self.symbols[s]

    def string(self, s):
        return self.img.new(FMT_BYTES, self.classes["String"].obj, data=s.encode("latin-1"))

    def array(self, items):
        return self.img.new(FMT_POINTERS, self.classes["Array"].obj, list(items))

    def association(self, key, value):
        return self.img.new(FMT_POINTERS, self.classes["Association"].obj, [key, value])

    def literal_obj(self, kind, value):
        if kind == "number":
            if SMALLINT_MIN <= value <= SMALLINT_MAX:
                return value
            cls = self.classes["LargeNegativeInteger" if value < 0 else "LargePositiveInteger"].obj
            mag = abs(value)
            return self.img.new(FMT_BYTES, cls, data=mag.to_bytes((mag.bit_length() + 7) // 8, "little"))
        if kind == "float":
            words = struct.unpack("<4H", struct.pack("<d", value))
            return self.img.new(FMT_WORDS, self.classes["Float"].obj, list(words))
        if kind == "string":
            return self.string(value)
        if kind == "symbol":
            return self.symbol(value)
        if kind == "char":
            return self.chars[ord(value)]
        if kind == "array":
            return self.array([self.literal_obj(k, v) for k, v in value])
        if kind == "true":
            return self.true
        if kind == "false":
            return self.false
        if kind == "nil":
            return self.nil
        if kind == "assoc":
            return self.assoc_by_id[value]
        raise CompileError(f"bad literal {kind}")

    def hashed(self, cls, fixed_fields, entries, key_of, place):
        """A hashed collection: fixed fields, then indexed slots; place(entry, slot)."""
        cap = 4
        while cap < 2 * len(entries) + 1:
            cap *= 2
        slots = [self.nil] * cap
        for e in entries:
            i = (key_of(e).oop >> 1) % cap
            while slots[i] is not self.nil:
                i = (i + 1) % cap
            slots[i] = e
            place(e, i)
        return slots

    def dictionary(self, cls_name, assocs):
        slots = self.hashed(None, 1, assocs, lambda a: a.fields[0], lambda e, i: None)
        return self.img.new(FMT_POINTERS, self.classes[cls_name].obj, [len(assocs)] + slots)

    def method_dictionary(self, methods):
        """methods: list of (selector Obj, CompiledMethod Obj)."""
        cap = 4
        while cap < 2 * len(methods) + 1:
            cap *= 2
        keys, values = [self.nil] * cap, [self.nil] * cap
        for sel, m in methods:
            i = (sel.oop >> 1) % cap
            while keys[i] is not self.nil:
                i = (i + 1) % cap
            keys[i], values[i] = sel, m
        vals = self.array(values)
        return self.img.new(FMT_POINTERS, self.classes["MethodDictionary"].obj, [len(methods), vals] + keys)

    def build(self, start, out):
        img = self.img
        need = ["Object", "Behavior", "ClassDescription", "Class", "Metaclass", "UndefinedObject", "ClassOrganizer",
                "True", "False", "SmallInteger", "String", "Symbol", "Array", "Character", "Association",
                "MethodDictionary", "CompiledMethod", "MethodContext", "BlockContext", "Message",
                "SystemDictionary"]
        for n in need:
            if n not in self.classes:
                raise CompileError(f"the kernel must define {n}")

        self.nil = img.new(FMT_POINTERS, None)
        self.false = img.new(FMT_POINTERS, None)
        self.true = img.new(FMT_POINTERS, None)
        specials = img.new(FMT_POINTERS, None)

        # classes and metaclasses first, so that every other object has its class
        for name in self.order:
            info = self.classes[name]
            info.obj = img.new(FMT_POINTERS, None, [self.nil] * len(self.all_class_ivars(name)))
            info.meta = img.new(FMT_POINTERS, None, [self.nil] * len(self.all_ivars("Metaclass")))
        metaclass = self.classes["Metaclass"].obj
        for name in self.order:
            info = self.classes[name]
            info.obj.cls = info.meta
            info.meta.cls = metaclass
        self.nil.cls = self.classes["UndefinedObject"].obj
        self.false.cls = self.classes["False"].obj
        self.true.cls = self.classes["True"].obj
        specials.cls = self.classes["Array"].obj

        self.chars = [img.new(FMT_POINTERS, self.classes["Character"].obj, [i]) for i in range(256)]

        for name in self.order:
            info = self.classes[name]
            sup = self.classes[info.superclass] if info.superclass else None
            o, m = info.obj, info.meta
            o.fields[0] = sup.obj if sup else self.nil
            o.fields[2] = self.format_of(name)
            o.fields[3] = self.array([self.string(v) for v in info.ivars])
            o.fields[5] = self.string(name)
            m.fields[0] = sup.meta if sup else self.classes["Class"].obj
            m.fields[2] = self.meta_format(name)
            m.fields[3] = self.array([self.string(v) for v in info.class_ivars])
            m.fields[5] = o
            for v in info.cvars:
                info.pool[v] = self.association(self.symbol(v), self.nil)
                self.assoc_by_id[id(info.pool[v])] = info.pool[v]
            if info.cvars:
                o.fields[6] = self.dictionary("Dictionary" if "Dictionary" in self.classes else "SystemDictionary",
                                              list(info.pool.values()))

        # the globals: every class, Smalltalk itself, the declared ones
        for name in self.order:
            self.globals[name] = self.association(self.symbol(name), self.classes[name].obj)
        for name, cname in self.global_inits:
            if cname is None:
                value = self.nil
            else:
                c = self.classes[cname]
                value = img.new(FMT_POINTERS, c.obj, [self.nil] * len(self.all_ivars(cname)))
            self.globals[name] = self.association(self.symbol(name), value)
        self.globals["CharacterTable"] = self.association(self.symbol("CharacterTable"), self.array(self.chars))
        self.globals["SystemOrganization"] = self.association(self.symbol("SystemOrganization"), self.nil)
        # Processor: a ProcessorScheduler with a list of ready processes for
        # each of eight priorities, and the process that runs the start
        processor = self.nil
        if "ProcessorScheduler" in self.classes:
            lists = self.array([img.new(FMT_POINTERS, self.classes["LinkedList"].obj, [self.nil, self.nil])
                                for _ in range(8)])
            main = img.new(FMT_POINTERS, self.classes["Process"].obj, [self.nil, self.nil, 4, self.nil])
            processor = img.new(FMT_POINTERS, self.classes["ProcessorScheduler"].obj, [lists, main])
        self.globals["Processor"] = self.association(self.symbol("Processor"), processor)
        smalltalk_assoc = self.association(self.symbol("Smalltalk"), self.nil)
        self.globals["Smalltalk"] = smalltalk_assoc
        for a in self.globals.values():
            self.assoc_by_id[id(a)] = a

        # the methods
        errors = []
        for name in self.order:
            info = self.classes[name]
            for meta, table, holder in ((False, info.methods, info.obj), (True, info.class_methods, info.meta)):
                compiled = []
                for sel, (src, path) in table.items():
                    try:
                        compiled.append((self.symbol(sel), self.compile(info, meta, src)))
                    except CompileError as e:
                        errors.append(f"{path}: {name}{' class' if meta else ''}>>{sel}: {e}")
                holder.fields[1] = self.method_dictionary(compiled)
        if errors:
            raise CompileError("\n".join(errors))

        smalltalk = self.dictionary("SystemDictionary", list(self.globals.values()))
        smalltalk_assoc.fields[1] = smalltalk

        cname, sel = start
        if cname not in self.classes or sel not in self.classes[cname].class_methods:
            raise CompileError(f"no class method {cname} class>>{sel} to start with")
        c = self.classes
        specials.fields = [
            c["SmallInteger"].obj, c["String"].obj, c["Array"].obj, c["MethodContext"].obj,
            c["BlockContext"].obj, c["Character"].obj, c["Message"].obj, c["CompiledMethod"].obj,
            c["Symbol"].obj, self.symbol("doesNotUnderstand:"), self.symbol("cannotReturn:"),
            self.symbol("mustBeBoolean"), self.array([self.symbol(s) for s in SPECIAL_SELECTORS]),
            self.globals["CharacterTable"].fields[1], c[cname].obj, self.symbol(sel),
            smalltalk_assoc, c["Point"].obj, self.globals["Processor"], c["Float"].obj,
        ]
        # every method's source and protocol, in its class's organization
        # (a ClassOrganizer, see ClassDescription>>organization)
        organizer = self.classes["ClassOrganizer"].obj
        for name in self.order:
            info = self.classes[name]
            for table, protocols, holder in ((info.methods, info.protocols, info.obj),
                                             (info.class_methods, info.class_protocols, info.meta)):
                sources = [self.association(self.symbol(sel), self.string(src))
                           for sel, (src, _) in table.items() if isinstance(src, str)]
                prots = [self.association(self.symbol(sel), self.symbol(protocols.get(sel, "as yet unclassified")))
                         for sel, (src, _) in table.items() if isinstance(src, str)]
                holder.fields[4] = img.new(FMT_POINTERS, organizer, [
                    self.dictionary("Dictionary", sources), self.dictionary("Dictionary", prots)])

        # the categories of the classes, as SystemOrganization: a Dictionary
        # from each category to the names of its classes, in order
        categories = {}
        for name in self.order:
            categories.setdefault(self.classes[name].category or "Uncategorized", []).append(name)
        self.globals["SystemOrganization"].fields[1] = self.dictionary("Dictionary", [
            self.association(self.symbol(cat), self.array([self.symbol(n) for n in names]))
            for cat, names in categories.items()])

        if "SymbolTable" in self.globals:
            self.globals["SymbolTable"].fields[1] = self.symbol_table()
        return img.write(out)

    def symbol_table(self):
        """An Array of every Symbol, each placed by its stringHash, as
        Symbol class>>intern: probes for them."""
        syms = list(self.symbols.values())
        cap = 256
        while cap < 4 * len(syms):
            cap *= 2
        slots = [self.nil] * cap
        for sym in syms:
            i = string_hash(sym.data) % cap
            while slots[i] is not self.nil:
                i = (i + 1) % cap
            slots[i] = sym
        return self.array(slots)

    def compile(self, info, meta, src, doit=False):
        node = Parser(src).method()
        mc = MethodCompiler(self, info, meta)
        header, literals, code = mc.compile(node, doit=doit)
        fields = [header]
        for kind, value in literals:
            if kind == "super":
                if meta:
                    fields.append(self.association(self.nil, info.meta))
                else:
                    fields.append(self.globals[info.name])
            else:
                fields.append(self.literal_obj(kind, value))
        return self.img.new(FMT_METHOD, self.classes["CompiledMethod"].obj, fields, code)

    # -- the --eval cases

    def add_cases(self, path):
        if "TestRunner" not in self.classes:
            raise CompileError("--eval needs TestRunner (tests/st/TestRunner.st)")
        self.define_class("Object subclass: #DoIt instanceVariableNames: '' classVariableNames: '' "
                          "category: 'Tests'")
        info = self.classes["DoIt"]
        cases = []
        with open(path, encoding="utf-8") as f:
            for lineno, line in enumerate(f, 1):
                line = line.rstrip("\n")
                t = line.strip()
                if not t or t == "#" or t.startswith("# "):     # a comment; #( and #foo are not
                    continue
                if "==>" not in line:
                    raise CompileError(f"{path}:{lineno}: expected `expression ==> printString`")
                expr, expected = (s.strip() for s in line.rsplit("==>", 1))
                sel = f"doIt{len(cases) + 1}"
                info.class_methods[sel] = (("doit", expr), f"{path}:{lineno}")
                cases.append((sel, expected, expr))

        def q(s):
            return "'" + s.replace("'", "''") + "'"
        arr = " ".join(f"#(#{sel} {q(exp)} {q(src)})" for sel, exp, src in cases)
        info.class_methods["cases"] = (f"cases\n\t^#({arr})", path)
        info.class_methods["run"] = ("run\n\t^TestRunner run: self", path)


def compile_doit_hook():
    """Builder.compile, taught the doIt methods that --eval adds."""
    original = Builder.compile

    def compile(self, info, meta, src, doit=False):
        if isinstance(src, tuple) and src[0] == "doit":
            p = Parser(src[1])
            temps, body = p.doit()
            sel = None
            for s, (v, _) in info.class_methods.items():
                if v is src:
                    sel = s
            node = Node("method", selector=sel, args=[], temps=temps, primitive=0, body=body)
            mc = MethodCompiler(self, info, meta)
            header, literals, code = mc.compile(node, doit=True)
            fields = [header]
            for kind, value in literals:
                if kind == "super":
                    raise CompileError("super in a doIt")
                fields.append(self.literal_obj(kind, value))
            return self.img.new(FMT_METHOD, self.classes["CompiledMethod"].obj, fields, code)
        return original(self, info, meta, src, doit)
    Builder.compile = compile


def main(argv):
    out, start, evals, files = None, None, None, []
    i = 0
    while i < len(argv):
        a = argv[i]
        if a == "-o":
            out = argv[i + 1]
            i += 2
        elif a == "--start":
            start = tuple(argv[i + 1].split(":", 1))
            i += 2
        elif a == "--eval":
            evals = argv[i + 1]
            i += 2
        else:
            files.append(a)
            i += 1
    if not out or not files or (not start and not evals):
        sys.exit(__doc__)
    compile_doit_hook()
    b = Builder()
    try:
        for f in files:
            b.read(f)
        if evals:
            b.add_cases(evals)
            start = ("DoIt", "run")
        size = b.build(start, out)
    except CompileError as e:
        sys.exit(f"stc: {e}")
    print(f"stc: {out}: {len(b.img.objects)} objects, {size} bytes, "
          f"{sum(len(c.methods) + len(c.class_methods) for c in b.classes.values())} methods")


if __name__ == "__main__":
    main(sys.argv[1:])
