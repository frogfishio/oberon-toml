# @oberon/toml

`@oberon/toml` loads a bounded settings subset of TOML 1.0 into caller-owned
Arena storage. It is MIT licensed and depends on exact `@oberon/stdlib =1.0.0`.
This is a subset, not a claim of complete TOML conformance.

## Consumer example

For a package available on the public registry, create `gritpack.toml` in an
empty directory:

```toml
[package]
name = "@oberon/toml-demo"
version = "0.1.0"
dialect = "oberon/07z"
encoding = "source/utf8"
files = ["src/**"]

[dependencies]
"@oberon/stdlib" = "=1.0.0"
```

The manifest pins stdlib directly because the example imports Arena. Run
`gritpack add @oberon/toml '=0.1.0'` and `gritpack verify`. Save this as
`src/Main.ob`:

```oberon
MODULE Main;
IMPORT T := TOML, A := Arena;

PROCEDURE main(): INTEGER;
VAR reader: T.Reader; doc: T.Document; limits: T.Limits;
    report: T.Report; pool: A.Handle; input: ARRAY 12 OF BYTE;
    scratch: ARRAY 32 OF BYTE; pos, port, i: INTEGER;
BEGIN
  input[0] := 112; input[1] := 111; input[2] := 114; input[3] := 116;
  input[4] := 32; input[5] := 61; input[6] := 32; input[7] := 56;
  input[8] := 48; input[9] := 56; input[10] := 48; input[11] := 10;
  T.Defaults(limits); limits.lineBytes := LEN(scratch);
  ASSERT(A.Open(pool, 1024) = A.Ok);
  ASSERT(T.Begin(reader, doc, pool, limits, report) = T.Ok);
  pos := 0;
  ASSERT(T.Feed(reader, doc, pool, input, pos, 5, scratch, report) = T.NeedInput);
  ASSERT(T.Feed(reader, doc, pool, input, pos, 12, scratch, report) = T.NeedInput);
  ASSERT(T.Finish(reader, doc, pool, scratch, report) = T.End);
  FOR i := 0 TO LEN(input)-1 DO input[i] := 0 END;
  FOR i := 0 TO LEN(scratch)-1 DO scratch[i] := 0 END;
  ASSERT((T.GetInt(doc, pool, "port", port) = T.Ok) & (port = 8080));
  ASSERT(A.Release(pool) = A.Ok)
RETURN 0 END main;
END Main.
```

Build with `oberon build . -O --heap-stats -o demo` and run `./demo`. The
example feeds a split line, finishes the document, overwrites both source and
scratch, reads the retained value and releases its arena. Success exits zero
and reports zero live records. The published compiler requires an allocating
heap for managed strings and Arena. Keep the lock; restore with
`gritpack sync --frozen` and run `gritpack verify`.

For a separately staged local hub, append `--hub "$hub" --ca "$ca"` to both
`gritpack add` and `gritpack sync --frozen`. The hub must serve TOML and its
pinned stdlib. Local fixture results do not establish public availability.

## Supported subset

The reader accepts bare and quoted keys, single-line basic and literal strings,
decimal INTEGER, Boolean values and comments outside strings. Quoted dots are
part of a single key. Tables, dotted keys, arrays, floats, date/time values and
multiline strings are outside this version. Unsupported syntax is rejected;
callers must not treat it as full TOML 1.0 coverage. Strings are UTF-8 checked.

`Defaults` sets limits of 1 MiB input, 4,096 physical-line bytes, 128 entries,
256 key bytes and 2,048 value bytes; those are also the fixed inline ceilings
except the configurable input byte budget. Callers may lower limits. `Begin`
requires a fresh document and an exclusive empty Arena. `Feed` consumes an
explicit source interval and keeps unfinished line bytes in caller scratch;
scratch must hold the configured line limit. `Finish` handles the final line
without a newline. Successful lookup is available only after Finish. For file
input `LoadFile` opens and closes the file, and reports cleanup status separately
from the primary error.

Retained keys and strings are copied into the caller-owned Arena; the caller
must release it. `GetInt`, `GetBool` and `CopyString` report Missing, WrongType,
NoSpace or Expired as applicable and preserve output on refusal. Resetting or
releasing the arena invalidates its document. Duplicate keys report both original
and duplicate one-based line and column, with absolute byte offsets. On failed
load the unpublished candidate is discarded and its exclusive arena is reset;
use a separate document and arena for a replacement so a prior good document
remains available.

## Checking a source checkout

Use Bosun and Captain 1.0.1+build-1029, Gritpack 1.2.91+build-1356,
Oberon 1.0.0+build-371 and the verified published stdlib 1.0.0 on Linux
x86-64. The compiler SHA-256 is
`1ad0fb64d32d69ad56d1055f87935aae6462aa99c4d7b04912b751e0f1f65c1f`.
Set `compiler` and `stdlib` to absolute paths; use a fresh absolute scratch and
one Victus gate unit per command.

```sh
bosun list --json
bosun check
bosun test compiler="$compiler" stdlib="$stdlib" scratch="$(mktemp -d)" suite=self profile=debug
bosun test compiler="$compiler" stdlib="$stdlib" scratch="$(mktemp -d)" suite=file profile=debug
bosun mutate compiler="$compiler" stdlib="$stdlib" scratch="$(mktemp -d)" profile=debug fault=duplicate
```

Run `debug` and `optimized` with heap statistics. The file suite creates and
removes a fresh private scratch child containing a valid multi-read settings
file and a duplicate-key file. Mutations `duplicate`, `premature` and
`escaped-key` must reach their designated self-client assertions. `wrong`
changes an expectation and is a runner control, not a product mutation. Run
each between clean and restored tests. A build failure is not detection. The
published stdlib source is verified before copying.

### Staged installation check

Run `bosun check` to produce `.bosun/toml.capsule`. With a read-only loopback
hub serving TOML and the pinned stdlib, an absolute CA path and compiler path,
and an existing fresh absolute scratch directory, run each as a separate
Victus gate unit with the same arguments:

```sh
bosun install compiler="$compiler" scratch="$scratch" hub="$hub" ca="$ca" path="$PATH"
bosun restore compiler="$compiler" scratch="$scratch" hub="$hub" ca="$ca" path="$PATH"
```

Install creates a consumer; restore copies its lock into a separate fresh
consumer with empty caches. Both compare the capsule with the lock and
installed files, then run the README example and require zero live records.
The local hub is prepared separately; neither task publishes.
