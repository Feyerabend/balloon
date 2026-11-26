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

Until M3, `tools/stc.py` compiles them. At bootstrap it evaluates only
class definitions and `Smalltalk at: #Name put: nil` (or `put: Class new`).

`kernel/` holds Object.st, Behavior.st, Magnitude.st, Collection.st,
Methods.st and System.st, read in that order.
