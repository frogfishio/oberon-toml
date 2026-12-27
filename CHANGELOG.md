# Changelog

## 1.0.1

- Works with every later 1.x of the standard library. 1.0.0 asked for exactly 1.0.0 of it, so a project could not take a newer
  one. The code has not changed.
- README: a sentence about the tests that this repository does not show is gone.

## 1.0.0

- `TOML` reads all of TOML 1.0 and 1.1 from a STRING, BYTES or a file into one plain value, to read by path or to walk, with
  the line and column of everything and with limits on size, depth and entries.
- An error is one sentence with its place. It never repeats a value.
- `Set` and `Remove` change a document, and a `Builder` makes one. `Finish` and `FinishValue` say which call was the first mistake, and where.
- `Format`, `FormatIndented`, `FormatBytes` and `SaveFile` write one, always so that a reader of TOML 1.0 understands it.
- `GetSource` gives a number or a date as the file has it. `IntOr`, `RealOr`, `BoolOr` and `TextOr` read with a default.
- `GetReal` takes an integer that a REAL holds exactly, and gives `Overflow` for every other. It never rounds one.
- `DateTime` has the field names of `@oberon/datetime`, and tells `-00:00` from `Z`.
