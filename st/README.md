# st — the Smalltalk sources of the image

Each directory is a layer. A layer may use the ones below it, never the
ones above, so that an edition can stop at any layer:

| Layer | Holds | Used by |
|-------|-------|---------|
| `kernel/`   | Object, Behavior, Class, numbers, collections, streams, processes, the compiler | every edition |
| `graphics/` | Point, Rectangle, Form, BitBlt, Pen, fonts, text display | every edition with a screen |
| `mvc/`      | Model-View-Controller, menus, Workspace, Transcript, browsers, Inspector, Debugger | `smalltalk`, `star` |
| `star/`     | the desktop, icons, generic keys, property sheets, documents | `star` |

Sources are in the Blue Book's chunk format: `!`-separated chunks, with
`!Class methodsFor: 'category'!` introducing a group of methods. The build
reads the layers in order into one image; an edition is the list of layers
and the expression that starts it. Assignment is written `:=`, for the
book's left arrow.

`tools/stc.py` compiles them into the first image, evaluating at
bootstrap only class definitions and `Smalltalk at: #Name put: nil` (or
`put: Class new`). At boot the compiler in `kernel/Compiler.st` compiles
them all again, and must make the same methods.

Sources are ASCII: the image's Strings are bytes.

`kernel/` holds Object.st, Behavior.st, Magnitude.st, Numbers.st, Collection.st,
Streams.st, Files.st,
Methods.st, Compiler.st and System.st; `graphics/` holds Graphics.st,
then the font (build/Font.st, made by tools/mkfont.py); `mvc/` holds
MVC.st and Tools.st (the Browser, the Inspector and the Debugger). They
are read in that order.
