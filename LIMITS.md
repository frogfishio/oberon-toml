# Limits

What a user can set, and what it is for, is in the README under "Limits". This page gives the reason for each number that stands in
the code.

## defaults
- Value: 16777216, 100, 500000
- Why: `Defaults` protects a program that reads files from strangers. Without `entries` a file of 16 MiB could take 3 GB of
  memory, because a value needs two bytes in a file such as `a = [1,1,1]` and up to 400 bytes of memory while it is read. With
  500,000 values it is 200 MB, as with the defaults of `CBOR.Document`. A lock file with 2,000 packages has 16,000. `depth`
  refuses what no person writes. The calls `...Within` take your own numbers.
- At the limit: `Parse`, `LoadFile` and the others give `TooLarge`, and `Explain` says which limit it was and where.

## deepest
- Value: 1000
- Why: reading, writing and changing a document call themselves once for each level, on the stack of your program. Debug on
  macOS, with a stack of 8 MB, 4,000 levels still worked and 8,000 ended the program with "stack exhausted". A thousand leaves
  three quarters of the stack to you.
- At the limit: a higher `depth` in the limits gives `InvalidRange`, a Builder or a change that goes deeper gives `TooLarge`.

## one-gibibyte
- Value: 1073741824, 2147483648, 4, 60, 2, 3
- Why: a document keeps its places in fields of four bytes, fifteen for each value, which is half the memory of fields of eight
  bytes. Such a field ends at 4 GiB. Texts with escapes are kept beside the source, so a source of 1 GiB takes at most 2 GiB,
  and nothing can grow past the end of a field. A change copies what is still used into a new text when more than half of the
  old one is not.
- At the limit: a higher `bytes` or `text` in the limits gives `InvalidRange`. A Builder with a longer text, and a change after
  which the keys and texts of a document have more than 2 GiB, give `TooLarge`.

## layout-of-a-node
- Value: 7, 8, 256, 512, 1440, 2147483648
- Why: seven bytes of a key fit in an INTEGER without its sign, and a comparison of two such numbers saves most comparisons of
  whole keys. A number takes two fields, 8 bytes. 256 and 512 are bits beside the numbers of the kinds. A field has no sign, and
  the distance of a time from UTC can be negative: it is kept with 1440 added, a day in minutes, so that the smallest one,
  -23:59, is 1. 0 is left for `-00:00`. 2147483648 is the sign of a
  number that is put together from two fields.
- At the limit: nothing happens. Longer keys are compared to their end.

## blocks-for-copying
- Value: 64, 480, 512, 1024, 4096
- Why: bytes are gathered in an array and added to a value of type BYTES or STRING a block at a time, because adding them one by
  one copies the whole value each time. Eight nodes, 480 bytes, are gathered before they are added. A change of a small document
  does not count what is not used as long as it is less than 1,024 bytes.
- At the limit: nothing happens. The block is handed over and the next one begins.

## width-of-a-line
- Value: 100
- Why: so many characters fit in a line on most screens. A longer array takes a line for each value. The same number keeps a
  small input from becoming a huge file: TOML repeats the whole path in each header, and a Builder, `AddValue` or `Set` can be
  given a long name once and a thousand small tables below it. Such a new table gets a header only if its path has at most 100
  bytes, and otherwise stands in braces: `name = {x = 1}`. A header adds 36 times what an empty table takes that was given in
  braces, and never more. A table that was read keeps its header at any length, since the file had it too.
- At the limit: the value is written in the other of the two forms. Both mean the same to every reader.

## length-of-a-name
- Value: 200
- Why: `Explain` puts names of files, paths and keys into its sentence, and those can come from a stranger. Without this a log
  could get a line of a megabyte.
- At the limit: the name is cut after 200 characters and `...` follows. The Error itself has the whole name.

## fixed-by-the-standard
- Value: 2, 3, 4, 5, 8, 9, 12, 23, 32, 59, 60, 1439, 9999, 999999999, 9223372036854775808.0
- Why: TOML, UTF-8 and the calendar fix them: the digits after `\x`, `\u` and `\U` and in a date, the quotes at the end of a
  text, the bytes of one character and of a byte order mark, the control characters, the last hour, minute and leap second. TOML
  writes a year with four digits. A nanosecond is the ninth digit after the point; TOML lets a reader drop what follows it. The
  last number is the first that no INTEGER holds.
- At the limit: a date, time or escape outside them is no TOML and gives `Syntax`, or `InvalidValue` where a program gives it.
