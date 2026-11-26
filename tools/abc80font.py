"""abc80font.py — fonts/abc80.txt, from the ABC80's character ROM.

    python3 -I tools/abc80font.py abcfont.h fonts/5x9.txt fonts/abc80.txt

abcfont.h is the character ROM of the Luxor ABC80 (1978), as the ABC80
emulators in github.com/Feyerabend/ABC80 have it: 7 rows of 5 columns a
character (bits 6 to 2 of each byte), and for g, j, p, q, y and the comma
two rows below. Its text characters are teletext's, in the Swedish
variant of ASCII: where ASCII has @ [ \\ ] ^ ` { | } ~ (and $), the ABC80
has É Ä Ö Å Ü é ä ö å ü (and ¤). Smalltalk needs the brackets, the bar
and the caret, so those eleven come from fonts/5x9.txt instead.

The output is in the form of fonts/5x9.txt, for tools/mkfont.py. It is
made once and kept; the ROM is not needed to build Balloon.
"""
import re
import sys

SWEDISH = "$@[\\]^`{|}~"


def main():
    rom_path, ascii_path, dst = sys.argv[1:4]
    text = open(rom_path, encoding="ascii").read()
    main_rom, _, desc_part = text.partition("descRom")
    rows = re.findall(r"\{((?:\s*0x[0-9A-Fa-f]{2},?){7})\s*\}", main_rom)
    if len(rows) < 128:
        sys.exit("abc80font: no character ROM in " + rom_path)
    rom = [[int(v, 16) for v in re.findall(r"0x[0-9A-Fa-f]{2}", r)] for r in rows]
    desc = {}
    for ch, a, b in re.findall(r"\['(.)'\]\s*=\s*\{(0x[0-9A-Fa-f]{2}),\s*(0x[0-9A-Fa-f]{2})\}", desc_part):
        desc[ch] = [int(a, 16), int(b, 16)]
    ascii_glyphs = {}
    for line in open(ascii_path, encoding="utf-8"):
        line = line.rstrip("\n")
        if len(line) > 2 and line[1] == " ":
            ascii_glyphs[line[0]] = line[2:]

    out = []
    for code in range(32, 127):
        ch = chr(code)
        if ch in SWEDISH:
            out.append(f"{ch} {ascii_glyphs[ch]}")
            continue
        bytes_ = rom[code] + desc.get(ch, [])
        while len(bytes_) > 7 and bytes_[-1] == 0:
            bytes_.pop()
        glyph = ["".join("#" if b >> (6 - x) & 1 else "." for x in range(5)) for b in bytes_]
        out.append(f"{ch} {'|'.join(glyph)}")
    with open(dst, "w", encoding="utf-8") as f:
        f.write("\n".join(out) + "\n")


if __name__ == "__main__":
    main()
