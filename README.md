# Type O

![The words "Slow and steady" typed four times, faster each time. The first line is crisp. Each line below is heavier, and the last one is in capitals, splattered and still red.](images/bleed.png)

Type O is a Markdown editor for the Mac. You write in plain text, and the page looks like ink printed on paper.
The faster you type, the more the ink bleeds. Capitals and exclamation marks land harder.
This is only how the page looks: the file stays plain Markdown. The bleed is kept in a small file of its own, so it is still there when you open the note again.
To stop all of this, click the drop in the toolbar and turn off "Fresh ink spreads".
It is written in [Blood](https://blood-lang.org) 0.0.20.

![Type O in light mode: the note list, the toolbar and a note with a highlight, to-dos, a quote and a picture](images/light.png)

![The same window in dark mode](images/dark.png)

## Build and run

You need a Mac with macOS 15 or later, the Xcode command line tools, and `blood` on your path or in `~/.blood/bin`.

    ./make_app.sh        # makes "Type O.app" in this folder
    open "Type O.app"

You can run `make_app.sh` again at any time. It replaces the old app only when the new one has passed every check.
Quit Type O before you rebuild.

The script builds the app on your own Mac and uses no Apple developer account. If you copy the finished app to a different Mac, macOS will block it until you allow it there.
After a rebuild, macOS may ask again if Type O can use your Documents folder.

## Test

    blood check src/main.blood
    blood test

To try the app without touching your own notes, set `TYPEO_DIR` to an empty folder:

    TYPEO_DIR=/tmp/typeo-try "Type O.app/Contents/MacOS/typeo"

`tools/drive.blood` can play clicks and keys from a file in a hidden window. The top of that file lists the commands.

## Where the notes live

- Notes are plain `.md` files in `~/Documents/Type O`. Choose another folder with "Change notes folder…" in the ••• menu.
- Notes save by themselves.
- A deleted note moves to `.trash` inside that folder. "Empty trash" removes it for good.
- Settings are in `~/Library/Application Support/Type O/settings`. The extra bleed of each note is in `ink` beside it. You can delete that folder: the notes then show plain ink.
- Pictures you add are copied to `pictures` inside the notes folder.
- To bring in a file from elsewhere, use "Import files…" in the ••• menu. It is copied into the notes folder.
  Type O cannot open a file that is dropped on its icon.

## Pictures

- Press ⇧⌘I, use the picture button, or paste a picture or a picture file. You cannot drag one into the window.
- PNG, JPEG, GIF, WebP and BMP files are shown. A moving GIF shows its first frame.
- The words in `![words](file)` are the caption.
- ⌘-click a picture to show its file in Finder.
- A picture on the web stays a link, because Type O never goes online.
- An exported web page or image leaves out what a camera stores in a photo, such as where it was taken. The copy in your notes folder keeps it.

## Spelling

![A misspelled word is marked, with a small menu of corrections below it](images/spelling.png)

- Type O uses the Mac's own spelling checker, in the languages it knows. Nothing leaves the Mac.
- Click an underlined word to replace it. "Learn spelling" teaches the word to the whole Mac.
- Code, tags and addresses are not checked. Neither are notes in the trash.
- To stop it, click the drop in the toolbar and turn off "Check spelling".

## Shortcuts

Notes

- ⌘N: new note
- ⌘P or ⌘O: go to a note by name
- ⇧⌘F: search all notes
- ⌥⌘↓ and ⌥⌘↑: next and previous note
- ⇧⌘⌫: move to trash
- ⇧⌘E: export as HTML
- ⌘S: save now

Text

- ⌘B, ⌘I, ⇧⌘X, ⌘E: bold, italic, strikethrough, code
- ⌘K: link
- ⇧⌘I: add a picture
- ⌘;: next misspelled word
- ⇧⌘M: mark
- ⌘1 to ⌘6, ⌘0: headings, body text
- ⇧⌘L, ⇧⌘O, ⇧⌘T, ⇧⌘U: bulleted list, numbered list, to-do, quote
- ⌘] and ⌘[: indent and outdent
- ⌘Z and ⇧⌘Z: undo and redo
- ⌘F, ⌘G, ⇧⌘G: find in note, next, previous

View

- ⌘\: show or hide columns
- ⇧⌘J: light or dark
- ⇧⌘D: focus
- ⌘= and ⌘-: text size

## License

MIT. See [LICENSE](LICENSE). Blood and its packages are fetched when you build, and have their own license.
