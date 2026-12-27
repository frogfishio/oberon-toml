# @oberon/toml

TOML, the format of configuration files, by [toml.io](https://toml.io): read a file by path, walk through it, change it, build it
and write it. It reads TOML 1.0 and 1.1 and writes what a reader of 1.0 understands. For Oberon-07z.

**Written files lose their comments.** `SaveFile` writes the values and nothing else, so do not use it on a file that people edit by
hand. More under [Writing](#writing).

```oberon
MODULE Main;
IMPORT TOML, C := IO.Console, Text;

CONST Service = """
  title = "demo"

  [server]
  host = "localhost"
  timeout = 3

  [[routes]]
  path = "/"

  [[routes]]
  path = "/admin"
  workers = 2
  """;

PROCEDURE Say(s: STRING);
VAR ignored: INTEGER;
BEGIN ignored := C.PrintLine(s)
END Say;

PROCEDURE main(): INTEGER;
VAR doc, routes, route: TOML.Value; err: TOML.Error; port, i, status: INTEGER;
BEGIN
  status := TOML.Parse(Service, doc, err);              (* or LoadFile("service.toml", doc, err) *)
  IF status # TOML.Ok THEN Say(TOML.Explain(err))
  ELSE
    port := 80;                                         (* stays if the file has none *)
    status := TOML.GetInt(doc, "server.port", port);
    IF status = TOML.Missing THEN status := TOML.Ok END;
    IF status # TOML.Ok THEN Say("server.port: " + TOML.Describe(status)) END;
    Say(TOML.TextOr(doc, "server.host", "?") + ":" + Text.FromInt(port));

    i := 0;
    IF TOML.Get(doc, "routes", routes) = TOML.Ok THEN
      WHILE TOML.Next(routes, i, route) DO
        Say("line " + Text.FromInt(TOML.Line(route)) + ": " + TOML.TextOr(route, "path", "?") +
            " has " + Text.FromInt(TOML.IntOr(route, "workers", 1)))
      END
    END
  END
RETURN status END main;
END Main.
```

Run it as shown below and it prints:

```text
localhost:80
line 7: / has 1
line 10: /admin has 2
```

## Getting started

The commands below use a Unix shell. Gritpack shows you the [Oberon](https://oberonlang.org) compiler licence and asks you to accept
it.

```sh
curl -fsSL https://get.gritpack.org/install/gritpack | sh
export PATH="$HOME/.frogfish/gritpack/bin:$PATH"
gritpack install oberon
oberon new demo
cd demo
gritpack add @oberon/toml '=1.0.0'
gritpack add @oberon/stdlib '=1.0.0'
```

Then put the program above in `src/main.ob` and run it with `oberon run`. You need Oberon 1.2.0 or later.

Do defaults, environment variables and options of the command line have to come together, or should a key that nobody knows be an
error? Then take `@oberon/config`, which reads its files with this library. Without it, put the defaults into your variables, read
the file over them, and then what `Process.Environment` and `Process.Argument` give. For the names of keys, walk through each table
with `Next` and compare `Key` with those that you know.

## Reading

`LoadFile` reads a file, `Parse` a `STRING` and `ParseBytes` the bytes of a UTF-8 text. `doc` changes only on `Ok`, so it is safe to
load a file again into the same variable.

A path is a key as TOML writes it, and `[0]` is the first place in an array: `server.port`, `routes[1].path`. A key with a dot or
another special character goes in quotes, as in the file: `hosts.'a.example'.port`. If a part of the path comes from a user or a
file, put it through `Quote`. `Path` gives the path of any value, and `Get` finds that value again by it.

| Call | Takes |
|---|---|
| `GetInt` | An integer |
| `GetReal` | A float, or an integer that a `REAL` holds exactly |
| `GetBool` | `true` or `false` |
| `GetText` | A text |
| `GetDateTime` | A date, a time or both |
| `GetSource` | Any of these, as the file writes it: `0xFF`, `1_000`, `1.10` |
| `Get` | Any value, also a table or an array, to read it in the same way |

**`GetReal` takes the integer `3` as well as `3.0`, and `GetReal` of `CBOR.Document` does not.** This is on purpose: a person writes
a TOML file, and writes `timeout = 3`. An integer over 2^53 that a `REAL` cannot hold is `Overflow` and is never rounded.

Each of them gives a status and changes the variable only on `Ok`:

- **`Missing`**: the file has no such value. If you put the default into the variable before the call, it stays there.
- **`WrongType`**: the file has the value, and it is of another kind: `port = "80"`.
- **`InvalidPath`**: the path in your program is not written correctly.

`IntOr`, `RealOr`, `BoolOr` and `TextOr` need no variable and give the value or your default. The path comes first and then the
default, also in `TextOr`, where both are texts and the compiler cannot notice an exchange. **They give the default for every
status but `Ok`, so also for `port = "80"`, without a word.** If the user should hear of that, look at the status:

```oberon
port := 80; status := TOML.GetInt(doc, "server.port", port);
IF (status # TOML.Ok) & (status # TOML.Missing) THEN Say("server.port: " + TOML.Describe(status)) END;
```

`Next` walks through a table or an array in the order of the file. `Key` gives the key of a value, `Kind` what it is, and `Line` and
`Column` where it is, so that your own messages can say it too.

The kind of a table is called `Map`, as in `@oberon/cbor`, so that a program can treat both in the same way. `KindName` says "a
table". An array of tables is an `Array` of `Map`s.

## Dates and times

`GetDateTime` fills a `DateTime`: its `kind` is one of `OffsetDateTime`, `LocalDateTime`, `LocalDate` and `LocalTime`, and the parts
that this kind does not have are 0. Digits of a second after the ninth are dropped.

To calculate with it, use [`@oberon/datetime`](https://github.com/frogfishio/oberon-datetime). The fields have the same names there.
This library does not need it:

```oberon
MODULE Main;
IMPORT TOML, DateTime, C := IO.Console, Text;

(* FALSE if t has no date, no time or no distance from UTC. *)
PROCEDURE ToMoment(t: TOML.DateTime; VAR m: DateTime.OffsetDateTime): BOOLEAN;
BEGIN
  m.date.year := t.year; m.date.month := t.month; m.date.day := t.day;
  m.hour := t.hour; m.minute := t.minute; m.second := t.second; m.nanos := t.nanos;
  m.offsetMinutes := t.offsetMinutes; m.offsetUnknown := t.offsetUnknown
RETURN t.kind = TOML.OffsetDateTime
END ToMoment;

PROCEDURE FromMoment(m: DateTime.OffsetDateTime; VAR t: TOML.DateTime);
BEGIN
  t.kind := TOML.OffsetDateTime; t.year := m.date.year; t.month := m.date.month; t.day := m.date.day;
  t.hour := m.hour; t.minute := m.minute; t.second := m.second; t.nanos := m.nanos;
  t.offsetMinutes := m.offsetMinutes; t.offsetUnknown := m.offsetUnknown
END FromMoment;

PROCEDURE main(): INTEGER;
VAR doc: TOML.Value; err: TOML.Error; t: TOML.DateTime; m: DateTime.OffsetDateTime; seconds, nanos, status, ignored: INTEGER;
BEGIN
  status := TOML.Parse("start = 2026-12-26T08:30:00+01:00", doc, err);
  IF status = TOML.Ok THEN status := TOML.GetDateTime(doc, "start", t) END;
  IF (status = TOML.Ok) & ToMoment(t, m) & (DateTime.ToUnix(m, seconds, nanos) = DateTime.Ok) THEN
    ignored := C.PrintLine(Text.FromInt(seconds));                       (* 1798270200 *)
    IF (DateTime.FromUnix(seconds + 3600, nanos, m) = DateTime.Ok) & (DateTime.AtOffset(m, 60, m) = DateTime.Ok) THEN
      FromMoment(m, t); status := TOML.SetDateTime(doc, "start", t);
      ignored := C.PrintLine(TOML.Format(doc))                           (* start = 2026-12-26T09:30:00+01:00 *)
    END
  END
RETURN status END main;
END Main.
```

A leap second, `second = 60`, is valid in TOML, and `@oberon/datetime` refuses it.

## Errors

`Explain(err)` is one sentence for a message or a log:

```text
service.toml, line 3, column 1: the key server.port is already defined on line 2
line 7, column 10: expected a comma or ] after the value
```

**It never repeats a value from the file, since that could be a secret.** It names a key only if that key is defined twice.
Characters that could break a line of a log are escaped. `Error` has the same as fields: `code`, `name`, `line`, `column`, `offset`,
`key`, `firstLine` and `firstColumn`.

| Status | Meaning |
|---|---|
| `Ok` | It worked. |
| `Missing` | There is no value at that path. |
| `WrongType` | There is a value at that path, but of another kind. |
| `InvalidPath` | The path is not written correctly. |
| `Syntax` | This is not TOML. A date that does not exist is one case of it. |
| `Duplicate` | A key or a table is defined twice, or added to after it is complete. |
| `InvalidUTF8` | The input is not UTF-8. |
| `Overflow` | An integer that does not fit in 64 bits, or for `GetReal` one that a `REAL` cannot hold exactly. |
| `TooLarge` | The input is over one of the limits. |
| `InvalidRange` | The limits themselves are out of range. |
| `NoSpace` | There is not enough memory for the values. Without memory for a text the program stops, as with every `STRING`. |
| `FileMissing` | There is no such file. |
| `CannotRead` | The file cannot be read. `Explain` says why. |
| `CannotWrite` | The file cannot be written. The old one is as it was. |
| `InvalidState` | The calls of a Builder do not fit together, or nothing was read into the Value. |
| `InvalidValue` | A `DateTime` that does not exist. |

## Limits

| Limit | Default | Highest | What it counts |
|---|---|---|---|
| `bytes` | 16 MiB | 1 GiB | The input |
| `depth` | 100 | 1,000 | Names and positions in the longest path |
| `entries` | 500,000 | None | Values of every kind, tables and arrays too |
| `text` | 16 MiB | 1 GiB | Bytes of UTF-8 in one text, key or number |

A value takes up to 400 bytes of memory while a document is read, and 60 bytes afterwards. The document keeps the source beside
them, with its comments. `ParseBytesWithin` and `LoadFileWithin` take your own limits. Call `Defaults` first and then change a
field. [LIMITS.md](LIMITS.md) gives the reason for every number.

## Changing

`Set`, `SetInt`, `SetText` and so on put a value at a path, and `Remove` takes one away.

- **`Set` makes what is missing on the way.** A typing mistake in a path makes a new key, without an error. The position that
  `Count` gives adds to the end of an array, and `Missing` is a position beyond that.
- A Value never changes: what you took from the document before is as it was.
- Each call makes the whole document again: with 20,000 values that takes a tenth or two of a second. To make many changes, use a
  Builder.
- What is new has `Line` and `Column` 0.

## Building

A `Builder` takes the document call by call: `PutInt`, `PutText` and so on for a key and its value in a table, `AddInt`, `AddText`
and so on in an array or after `AddKey`.

```oberon
MODULE Main;
IMPORT TOML, C := IO.Console;

PROCEDURE main(): INTEGER;
VAR b: TOML.Builder; err: TOML.Error; text: STRING; status, ignored: INTEGER;
BEGIN
  TOML.BeginMap(b);
    TOML.PutText(b, "title", "demo");
    TOML.AddKey(b, "server"); TOML.BeginMap(b); TOML.PutInt(b, "port", 8080); TOML.EndMap(b);
    TOML.AddKey(b, "routes"); TOML.BeginArray(b);
      TOML.BeginMap(b); TOML.PutText(b, "path", "/"); TOML.EndMap(b);
    TOML.EndArray(b);
  TOML.EndMap(b);
  status := TOML.Finish(b, text, err);
  IF status = TOML.Ok THEN ignored := C.PrintLine(text) ELSE ignored := C.PrintLine(TOML.Explain(err)) END
RETURN status END main;
END Main.
```

```text
title = "demo"

[server]
port = 8080

[[routes]]
path = "/"
```

The calls give no status. The Builder keeps the first mistake and ignores what follows, and `Finish` names it: `call 6, in users[0]:
a value in a table needs a key before it`. The number counts your calls from 1. `FinishValue` gives the document as a Value, for
`SaveFile` or to change it. In `PutText`, `PutNumber` and `SetText` the key or path comes first and then the text.

## Writing

`SaveFile` writes a file, and `Format`, `FormatIndented` and `FormatBytes` give the text.

- **Comments and blank lines are not kept.** To change one line of a file that belongs to a person, tell the person what to
  change.
- In each table its values come first and then its tables, because TOML gives all that follows a header to that header. So a
  table can change its place.
- What the file has in brackets stays in brackets, and what has dotted keys keeps them: `server.port = 80`. Every other table gets
  a `[header]`, and an array of tables `[[headers]]`.
- **A file that was read is written with at most three times its bytes**, but for the spaces that you ask for, whatever is in it. A
  new table from a Builder or `Set` gets a header only if its path has at most 100 bytes, and otherwise stands in braces, because
  each header repeats the whole path. That is at most 36 times what you gave.
- An array of more than 100 bytes takes a line for each value, and a text of several lines stands between `"""`. `Format` puts
  each on one line.
- Numbers, dates and times keep the text that they had. Only a time without seconds, which TOML 1.0 does not know, gets `:00`.

`SaveFile` writes a new file and gives it the name of the old one when it is whole. So another program sees the old file or the new
one, and a failure leaves the old one. The new file can be read and written only by its owner (mode 0600), whatever the rights of
the old one were. If the path is a symbolic link, the link is replaced by the file.

## How it reads TOML

The specification leaves some choices open. This library makes these:

- It reads 1.1 always and does not say that a file is no valid 1.0. New in 1.1 are tables in braces over several lines and with
  a comma at the end, `\e` and `\xHH` in a text, and times without seconds.
- The end of a line in a text of several lines is always one line feed, also when the file has CR LF.
- A float that is too large is infinite, and one that is too small is 0, as in IEEE 754.
- The second 60 is accepted where a leap second can be: with an offset, only at the end of a month in UTC. Without one, in any
  minute.
- `-00:00` is a time in UTC whose local offset nobody knows: `offsetUnknown`.
- A byte order mark at the very start is skipped, because Windows editors write one. Lines and columns count as if it were
  absent; `offset` counts its three bytes. Elsewhere it is allowed only in texts and comments.

## Speed

Milliseconds, with `-O`, first with Oberon 1.3.0 and then with 1.2.0:

| Work | Apple M1, macOS | Intel Core i9-9980HK, Linux |
| --- | --- | --- |
| Read a lock file with 2,000 packages, 472 KB | 28, 62 | 57, 105 |
| Write it | 15, 45 | 34, 85 |
| Read one table with 20,000 integers, 358 KB | 115, 154 | 250, 310 |
| Read a text of 1 MiB | 4, 43 | 7, 62 |
| Change one value of 20,000 | 74, 104 | 185, 180 |

A `GetInt` takes 2 to 7 microseconds, and reading a file of three lines 10 to 27. These are the best of five or six runs while other
programs used both machines too.

## What was checked

- 577 documents against `tomllib` of Python 3.14, a third reader for TOML 1.0.
- A second reader, written from the specification of TOML 1.1, on the same documents and on 2,000 new ones from a seed in each
  run, about half of them no valid TOML. Both gave the same keys, kinds and values in the same order, or refused the text. With
  two other seeds they agreed on 12,000 more.
- Everything that was read is written, read again and compared, and changed at a place from the seed.
- The words and rules of TOML 1.1 one by one, each limit at its last value and one beyond, long texts across every block, and
  keys that begin with each other.
- The numbers of the kinds and statuses, and the calls that the document libraries share.
- The size of what is written, for names and depths that grow, from files, a Builder and `Set`.
- 65 faults that were planted in the library on purpose. The tests notice every one.

It was not run against [toml-test](https://github.com/toml-lang/toml-test), the collection that many readers of TOML are checked
with.

The tests were run on macOS arm64 and Linux x86-64, with Oberon 1.2.0 and, on Linux, 1.3.0 too.

## Running the tests

```sh
git clone https://github.com/frogfishio/oberon-toml.git
cd oberon-toml
gritpack sync
oberon run --member tests
oberon run --member tests/aligned
oberon run --member tests/oracle
```

Exit status 0 means that every test passed. A failure names the line that failed. `benchmarks` measures the speed on your computer:
build it with `-O`.

## Licence

MIT, see [LICENSE](LICENSE).
