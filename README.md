# TOML settings for Oberon

Read a program's settings from a file written in [TOML](https://toml.io/en/v1.0.0),
such as

```toml
# where the service listens
host = "example.org"
port = 8_443
debug = false   # true while testing
```

and ask for each by its key. The file can come in whatever pieces it arrives, or
straight from a path. Every setting is copied into an
[Arena](https://oberonlang.org) of yours, so it stays readable after your
buffers are reused, and is gone when you reset or release the Arena. A load that
fails leaves nothing behind, and an earlier document stays as it was, so a
program can try a new settings file and keep the old one if it is wrong.

It reads a part of TOML 1.0, the part a flat settings file uses: bare and quoted
keys, strings on one line with every escape, decimal integers, `true` and
`false`, and comments. Tables, dotted keys, arrays, floating-point numbers,
dates and strings over several lines are not read: a file that uses them is
refused, and the reply says where, so it is never read as something it is not.

## Getting started

The commands below use a Unix shell. Gritpack shows you the
[Oberon](https://oberonlang.org) compiler licence and asks you to accept it.

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new settings
cd settings
gritpack add @oberon/toml '=0.1.0'
gritpack add @oberon/stdlib '=1.0.0'
```

TOML keeps what it reads in an `Arena` from the standard library. Put this in
`src/main.ob`:

```oberon
MODULE Main;
(* Load a few settings, given in two pieces, and print them. *)
IMPORT T := TOML, A := Arena, IO, C := IO.Console, Text, Bytes;

VAR file: ARRAY 256 OF BYTE;   (* the settings, as a file would hold them *)
    size: INTEGER;             (* how much of it is used *)

(* Add one line to the file. *)
PROCEDURE Line(text: STRING);
VAR bytes: BYTES; i: INTEGER;
BEGIN
  bytes := Text.Encode(text);
  FOR i := 0 TO LEN(bytes) - 1 DO file[size] := bytes[i]; INC(size) END;
  file[size] := 10; INC(size)
END Line;

PROCEDURE main(): INTEGER;
VAR reader: T.Reader; doc: T.Document; limits: T.Limits; report: T.Report;
    pool: A.Handle; scratch, name: ARRAY 64 OF BYTE; part: Bytes.Range;
    pos, port, used, at: INTEGER; debug: BOOLEAN; host: STRING;
BEGIN
  size := 0;
  Line("# where the service listens");
  Line("host = \"example.org\"");
  Line("port = 8_443");
  Line("debug = false   # true while testing");

  T.Defaults(limits); limits.lineBytes := LEN(scratch);
  ASSERT(A.Open(pool, 4096) = A.Ok);
  ASSERT(T.Begin(reader, doc, pool, limits, report) = T.Ok);
  pos := 0;
  ASSERT(T.Feed(reader, doc, pool, file, pos, 40, scratch, report) = T.NeedInput);
  ASSERT(T.Feed(reader, doc, pool, file, pos, size, scratch, report) = T.NeedInput);
  ASSERT(T.Finish(reader, doc, pool, scratch, report) = T.End);

  used := 0;
  ASSERT(T.CopyString(doc, pool, "host", name, used) = T.Ok);
  ASSERT(Bytes.Prefix(name, used, part) & (Text.DecodeField(name, part, host, at) = 0));
  ASSERT(T.GetInt(doc, pool, "port", port) = T.Ok);
  ASSERT(T.GetBool(doc, pool, "debug", debug) = T.Ok);
  ASSERT(C.PrintLine(host + ":" + Text.FromInt(port)) = IO.Ok);
  IF debug THEN ASSERT(C.PrintLine("debug on") = IO.Ok)
  ELSE ASSERT(C.PrintLine("debug off") = IO.Ok)
  END;
  ASSERT(A.Release(pool) = A.Ok);
  RETURN 0
END main;
END Main.
```

`oberon run` prints:

```text
example.org:8443
debug off
```

The first piece ends in the middle of the `host` line. `Feed` keeps that part in
`scratch` until the rest comes, so leave `scratch` alone between calls.

## Loading

```oberon
PROCEDURE Defaults*(VAR limits: Limits);
PROCEDURE Begin*(VAR reader: Reader; VAR doc: Document; VAR pool: Arena.Handle;
                 limits: Limits; VAR report: Report): INTEGER;
PROCEDURE Feed*(VAR r: Reader; VAR d: Document; VAR pool: Arena.Handle;
                src: ARRAY OF BYTE; VAR pos: INTEGER; limit: INTEGER;
                VAR scratch: ARRAY OF BYTE; VAR report: Report): INTEGER;
PROCEDURE Finish*(VAR r: Reader; VAR d: Document; VAR pool: Arena.Handle;
                  VAR scratch: ARRAY OF BYTE; VAR report: Report): INTEGER;
PROCEDURE LoadFile*(VAR d: Document; VAR pool: Arena.Handle; path: STRING; limits: Limits;
                    VAR input, scratch: ARRAY OF BYTE; VAR report: Report): INTEGER;
```

**`Limits`** says what a load accepts: `inputBytes`, the whole input;
`lineBytes`, the longest line, not counting its ending; `entries`, how many
settings; `keyBytes` and `valueBytes`, the longest key and string once their
escapes are decoded. **`Defaults`** accepts 1 MiB of input and nothing tighter:
it sets the other four to the same number, which no line, key or count can pass.
Lower any of them as you need; none has a ceiling of its own.

**`Begin`** starts a load into `doc` and `pool`. `doc` must be fresh: a
`Document` that was never loaded, or one whose load failed. `pool` must be
empty, and is the document's alone until you reset it. A negative limit, or a
`lineBytes` or `keyBytes` of 0, gets `InvalidRange`, and an earlier document or
a used Arena `InvalidState`; neither changes anything.

**`Feed`** reads `src` from `pos` up to, but not including, `limit`, and leaves
`pos` at the first byte it has not used. `limit` is a position in `src`, not a
number of bytes. It returns `NeedInput` when it has used every byte: give it the
next piece. `scratch` must hold `lineBytes`, or the call gets `ShortBuffer` and
changes nothing. `src` and `scratch` must be different arrays. Lines may end in
LF or CR LF.

**`Finish`** says that the input has ended. It reads the last line, if the
input does not end with a line ending, and returns `End`: the document is
complete and can be read. Before that, every read gets `InvalidState`.

**`LoadFile`** does all of this for the file at `path`. It reads the file a
piece at a time into `input`, which may be any length, and returns `Ok` when the
document is complete. It closes the file, whatever happens; if closing fails
too, `report.cleanup` holds what the file system said.

When a load fails, the Arena is reset, so it is empty again, the document is
fresh, and every later call to that `Reader` gets `InvalidState`. `report`
says where it stopped: `line` and `column`, counted from 1, and `offset`, the
position in the whole input, counted from 0. A key set twice also gives where
it was first set, in `previousLine`, `previousColumn` and `previousOffset`.
`report.cleanup` holds what resetting the Arena returned, which is `Arena.Ok`
unless the Arena was released meanwhile.

To replace settings that are in use, load the new file into a second
`Document` and `Arena.Handle`, and switch to it only when the load succeeds.

### What can go wrong

| Status | What it means |
|---|---|
| `Syntax` | The line is not a setting: no `=`, a bad escape, an integer with a leading zero or a misplaced `_`, an unclosed string, or a control character |
| `Unsupported` | TOML this library does not read, such as a table, a dotted key, an array, a float, a date or text after a value |
| `BadUTF8` | Bytes that are not UTF-8, or an escape that is not a Unicode character |
| `Duplicate` | A key that was already set, also when written another way, such as `port` and `"port"` |
| `TooLarge` | Past one of your limits, or an integer outside 64 bits |
| `StorageFull` | The Arena cannot hold the document |
| `IOFailed` | `LoadFile` could not open or read the file |
| `ShortBuffer` | `scratch` is shorter than `lineBytes`. Nothing changed |
| `InvalidRange` | A limit no load can keep to, or `pos` and `limit` do not lie within `src`. Nothing changed |
| `InvalidState` | The reader, document or Arena is not the load in progress, or more input came after `Finish` |

## Reading settings

```oberon
PROCEDURE GetInt*(d: Document; pool: Arena.Handle; key: STRING; VAR value: INTEGER): INTEGER;
PROCEDURE GetBool*(d: Document; pool: Arena.Handle; key: STRING; VAR value: BOOLEAN): INTEGER;
PROCEDURE CopyString*(d: Document; pool: Arena.Handle; key: STRING;
                      VAR dst: ARRAY OF BYTE; VAR used: INTEGER): INTEGER;
```

Each finds the setting by its key, compared as UTF-8 bytes, so a key written
with escapes in the file is found by the characters they stand for.
**`GetInt`** and **`GetBool`** put the value in `value`. **`CopyString`** copies
the string's UTF-8 bytes into `dst` from `used`, and moves `used` past them. A
document holds what was read, not your buffers: they can be reused at once.

When a read returns anything but `Ok`, `value`, `dst` and `used` are as they were:

| Status | What it means |
|---|---|
| `Missing` | No setting has that key |
| `WrongType` | The setting is another kind of value |
| `NoSpace` | The string does not fit in `dst` after `used` |
| `Expired` | The Arena was reset or released since the load |
| `InvalidRange` | `used` does not lie within `dst`, or the key holds a character that has no UTF-8 form |
| `InvalidState` | The document is not complete |

A status that two procedures share has the same value in both: `Ok`, `End`
and the rest above, from 0 to 16.

## What it costs

A document keeps each setting's key and string in the Arena, and beside them
72 bytes for the setting and a slot of 16 bytes in an index with at least twice
as many slots as settings. Each of these doubles as the document grows, and
what it outgrows stays in the Arena until the Arena is reset, so a setting takes
at most 416 bytes and four times its key and string. Settings with keys and
strings of about 15 bytes fit in 512 bytes each. `A.Open` sets the whole Arena
aside at once, so give it what your largest file needs; when it is too small,
the load stops with `StorageFull` and gives it back empty. Finding a key takes
the same time however many settings there are, so a load takes time in step
with the length of the file. Nothing else is allocated: your `scratch` holds
the longest line, and `input` each piece of a file.

On an AMD Ryzen 5 8645HS, one core loads and then reads back over 60 thousand
settings a second, in a program built with `oberon run --release`. The benchmark
is in [the repository](https://github.com/frogfishio/oberon-toml/tree/main/benchmarks).
To measure your own machine, set up [as for the tests](#running-the-tests) and
run this, which loads and reads back 200 thousand settings:

```sh
oberon run --release --member benchmarks -- 200
```

[LIMITS.md](LIMITS.md) has every limit, why it is there, and what happens at it.
They come from TOML, UTF-8 and the size of an integer. A document may be as
large as your limits and your Arena allow.

## Running the tests

With Oberon installed as above:

```sh
git clone https://github.com/frogfishio/oberon-toml
cd oberon-toml
gritpack sync
oberon run --member tests
```

No output and exit status 0 mean that every test passed. A failure names the
line that failed.

## Learn more

- [oberonlang.org](https://oberonlang.org) teaches the language and has its reference.
- [toml.io](https://toml.io/en/v1.0.0) is the TOML 1.0 specification.
- [gritpack.org](https://gritpack.org/install/) explains the package manager.

## Licence

[MIT](LICENSE). Copyright (c) 2026 Alexander R. Croft. Published by Frogfish LLC.
