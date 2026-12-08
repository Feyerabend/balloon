# PLAN — a score on the Star desktop, after Mockingbird

Mockingbird was a music editor made at PARC about 1980 by John Maxwell
and Severo Ornstein, written in Mesa on the Dorado (Maxwell & Ornstein,
*Mockingbird: A Composer's Amanuensis*, Xerox PARC CSL-83-2, January
1983). The composer played into it; it kept what was played, as a piano
roll, and helped turn that into notation, leaving the musical decisions
to the composer. Its history, what came before it and what after, is in
[HISTORY.md](HISTORY.md), section 6.

Balloon's version is a new kind of thing on the Star desktop, as the
paintings and card stacks are (S4): a **score**, opened, edited where it
lies, given properties, printed, played. Like the Star layer itself, it
is a "what if": Mockingbird was its own program, not a Star document.

## What there is already, and what is missing

| Needed | In Balloon now |
|---|---|
| Files in and out | Yes. A file dropped on the page becomes one of the machine's files; `primRead:` answers its bytes as a String; export gives one back. A `.mid` needs no change below Smalltalk. |
| Exact time values | Yes. Fractions: a dotted quarter is `3/8`, a triplet eighth `1/12`. |
| Background processes, Delays | Yes (M7), and a semaphore signalled every slice. |
| Printing | Yes, the Star's printer, a page a second. |
| Sound | **No.** Nothing in `vm/` or `host/`. |
| Key up | **No.** `host.js` sends only key downs, so the computer's keys cannot play notes of a length. |
| MIDI in | **No.** |
| Music symbols | **No.** Our own bitmaps, as the font was made: no Xerox or engraved artwork. |

## The model

- `StarScore` (a `StarObject`): its staves, its key, meter and tempo, and
  two lists of notes kept side by side, as Mockingbird kept them:
  - the **performance**: what was played or read from a file, each note
    a pitch, a start and a length in milliseconds, and a velocity;
  - the **notation**: each note a pitch, a start and a length as
    Fractions of a whole note, a voice, a staff, and how it is spelled
    (C sharp or D flat), with ties, rests and beams worked out from
    these.
- Transcription goes from the first to the second, step by step, each
  step a command the composer gives and can undo: set the beat (from a
  tap or from the tempo), quantize to a grid (eighths, sixteenths,
  triplets), split between the staves at a pitch, separate voices, spell
  in the key. Nothing is decided once and hidden.

## The views

- **Piano roll** (`StarRollView`): time across, pitch up, a bar for each
  note; select, move, stretch, delete. This is where a performance is
  seen as it was played.
- **Score** (`StarScoreView`): staves, clefs, key and time signatures,
  notes, rests, ties, beams, bar lines; the page broken into systems as
  documents are broken into pages. Select a note and the same note is
  selected in the roll.
- Both under one `StarWindow`, with commands in its header (Play, Stop,
  Quantize, Split, Spell), and a property sheet (PROPS) for key, meter,
  tempo, grid and sound.
- The Star's keys keep their meaning: MOVE and COPY notes, DELETE,
  AGAIN, UNDO, and STOP to stop playing.

## Sound

One new primitive and its host side:

- `Sound play: pitch velocity: v at: ms for: ms` — a note, scheduled at a
  time on the machine's millisecond clock; `Sound silence` stops them all.
  The next free primitive numbers after 160.
- `host.js`: Web Audio, a plain waveform with a short envelope (square or
  triangle, in keeping with the period), started when the page is first
  clicked, as browsers require.
- The player is a Smalltalk process that sends notes a little ahead of
  time (say 200 ms), so that the machine's slices do not make the
  rhythm uneven; STOP ends the process and silences the host.
- The native host writes each note to a log instead of sounding it, so
  `make test` can check what was played, note by note.

## Input, in order of need

1. **The mouse and keys** in the score: place a note at a pitch, choose
   its value from a palette, as in a painting. No host change.
2. **MIDI files** read and written in Smalltalk (`StarMidiFile`): the
   standard file format is small (a header, tracks, delta times, note on
   and off). A performed file is the nearest thing to Mockingbird's
   input, and lets transcription be built and tested before any live
   playing.
3. **Live playing.** The host passes key ups as well as downs, and Web
   MIDI where the browser has it (Chrome and Edge; not Safari), as
   events with times, through a new primitive and a semaphore as the
   keyboard does. The computer's two rows of letters as a piano when the
   roll is active. Recording fills the performance list.

## Milestones

- **S5.1 Sound.** The primitive, Web Audio, the native log, a test
  that plays a scale and reads the log back. *Done:* primitives 161
  (a note) and 162 (silence) through `host_sound`; `Sound`, `Note` and
  `NotePlayer` in `st/kernel/Sound.st`; `tests/st/Sound.st` against
  `tests/sound.expected`. Try `Sound scale` in a workspace.
- **S5.2 The score.** `StarScore` with notation only; the score view,
  one staff, our own symbols; notes placed and edited with the mouse;
  played; printed. An icon and a property sheet. *Done,* in `st/star/Score.st`:
  one staff, treble or bass; seven keys, four meters, four tempos on its
  property sheet; a melody of notes and rests as exact Fractions,
  spelled in the key, with accidentals kept through the bar; systems
  that break to the window's width. The values on the left as a
  palette; a click on a note selects it and a drag moves it, a click
  elsewhere on the staff puts a note there; arrows, `#` and `-`, `1`–`5`,
  `.` and `r` from the keys; Play from the note selected, STOP; UNDO;
  COPY into a document or to the printer (the painting and the score
  are both "pictures" there now). Ode to Joy is on the desktop to begin
  with. Not yet: chords, ties across bars, beams (S5.4).
- **S5.3 MIDI files.** Read and write; a dropped `.mid` becomes a score's
  performance; the piano roll. *Done:* `MidiFile` in `st/kernel/Midi.st`
  reads formats 0 and 1 (tempo changes, running status, note offs as
  note ons of velocity 0, the channels kept apart) into Notes in
  milliseconds, and writes format 0 at 500 ticks a quarter, a tick a
  millisecond, so what is written comes back the same. A score keeps a
  performance beside its notation; Roll, in its header, shows it as a
  piano roll in lines (`st/star/Roll.st`), and a score with no
  performance is given one from its notes. In the roll: select, drag in
  time and pitch, stretch by the end, arrows, DELETE, UNDO, Play from
  the note selected; Export writes what is shown as a `.mid`. The
  desktop looks among the files once a second, and a new `.mid` (one
  dropped on the page) becomes a score there, selected. Tests:
  `tools/mkmidi.py` writes `ode.mid` and `ode-played.mid` and the
  played file's notes as Python works them out; `tests/st/Midi.st`
  reads both and compares. The notation is not yet made from a
  performance: that is transcription, S5.4.
- **S5.4 Transcription**, in two parts.
  - **S5.4a A melody.** *Done,* in `st/star/Notate.st`: Notate, in the
    score's header, writes the performance out as the score's notes.
    The first note begins a bar at the sheet's tempo, and the beat is
    then followed from note to note (where Mockingbird's composer beat
    in the bars), so a player slowing down is followed; notes are put
    on the sheet's grid (quarters, eighths or sixteenths); a silence
    shorter than a quarter and than the note is the note let go early,
    longer ones are rests; values are tied across bars and where one is
    not enough, and off the beat written up to the next beat; eighths
    and sixteenths in a beat are beamed, and ties are drawn (`t` ties
    or unties the note selected). Notes struck together: the highest is
    kept. UNDO takes it all back. The test: the uneven, slowing
    `ode-played.mid` notates exactly as the written one.
  - **S5.4b Chords, voices and two staves.** *Done:* an item is a note,
    a chord or a rest; a score has two voices, laid out together in
    columns of what begins at once (Mockingbird's syncs), each column
    as wide as its shortest value needs. Piano, on the sheet, gives two
    staves, treble and bass, joined and barred together, the first
    voice on the upper and the second on the lower; on one staff the
    first voice's stems go up and the second's down. In a chord a head
    a step from the next is put beside the stem, and accidentals close
    together are staggered. Click in the column of the note selected
    to add to its chord; the palette's last box (or `v`) chooses the
    voice, and on the piano's staves the staff clicked does. Notate
    makes chords of what begins together and, for the piano, parts the
    hands at middle C; a MIDI file that goes well below and above
    middle C is given the piano's staves. Tested with `ode-hands.mid`
    (the tune, and a chord a bar in the left hand).
- **S5.5 Live playing.** Key ups, Web MIDI, recording.
- **Docs.** A section in HISTORY.md (Mockingbird, and where Balloon
  differs), the score in GUIDE.md, and a TUTORIAL.md example (a new
  transcription step written by the reader).

## Tests

As for the rest of the Star: expressions with expected values for the
model (Fractions of notes, quantizing, spelling in a key), a MIDI file
written and read back the same, the native sound log, and the screen
test driving a score with events and looking at its pixels.

Test MIDI files are **made by a tool of our own** (`tools/mkmidi.py`):
a tune in the public domain, written out once exactly and once with its
timing and velocities made uneven by a fixed seed, as if played. The
repository then holds no one else's files and the tests are the same at
every run. Files found elsewhere are for trying things by hand, dropped
on the page, not committed.

## Open questions

- One staff or the piano's two from the start?
- How much of the Star's text (lyrics, titles, a score inside a
  document's frame) in the first round?
- A sound of its own for each staff, or one for all?
