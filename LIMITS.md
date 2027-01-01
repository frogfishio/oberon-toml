# Limits

Every number this library holds something to is here: a size, a count, a length,
a depth or a time. Each has the reason its users need it, and says what happens
when it is reached. Two come from [TOML 1.0](https://toml.io/en/v1.0.0) and
[UTF-8](https://www.rfc-editor.org/rfc/rfc3629), one from the size of an Oberon
INTEGER, and one is how the index of keys grows. The library sets no bound of
its own on a document.

You choose how much input, how long a line, key and value, and how many entries
a load accepts, in `Limits`. `Defaults` accepts 1 MiB of input and nothing
tighter. A document's entries, their index and the text of their keys and
strings grow in the Arena you give it, so the Arena's capacity, which you also
choose, bounds what a document can hold. Your `scratch` holds the longest line,
and for `LoadFile` your `input` holds each piece read from the file.

An integer is a signed 64-bit value, as TOML 1.0 requires: from
-9223372036854775808 to 9223372036854775807. One past either end stops the load
with TooLarge at the digit that goes past it, rather than being rounded or cut.

## unicode-escapes
- Value: 4, 8
- Why: TOML 1.0 writes a character in a basic string as `\u` and exactly four hexadecimal digits, or `\U` and exactly eight. With fewer, the digits that follow would be read as part of the character, so the string would hold another one than it does in every other TOML reader.
- At the limit: an escape with fewer digits stops the load with Syntax at the first byte that is not a hexadecimal digit. A value that is not a Unicode scalar value stops it with BadUTF8.

## utf-8
- Value: 4
- Why: UTF-8, as RFC 3629 defines it, writes every Unicode scalar value in at most four bytes. Keys are kept as UTF-8, and the key you look up is turned into the same bytes one character at a time; no character needs more.
- At the limit: there is no longer character. A key you look up that holds a surrogate, which is not a scalar value and has no UTF-8 form, gets InvalidRange, and your value is left as it was.

## integer-bytes
- Value: 8, 16
- Why: an Oberon INTEGER is 64 bits, 8 bytes. Each entry keeps its positions, lengths and value in the Arena in that many bytes each, and each slot of the index two of them, 16 bytes: the entry's number and the hash of its key. So any integer the library handles is kept whole.
- At the limit: there is no larger integer to keep.

## index
- Value: 2
- Why: keys are found through an index in the Arena with at least twice as many slots as entries. A search then ends at a free slot after about two looks, however many entries there are, so loading and reading take the same time for each entry in a large document as in a small one.
- At the limit: when an entry would fill more than half the slots, the index is made twice as large in the Arena and every entry placed in it again. The old ones stay in the Arena until it is reset, so together they take fewer than eight slots, of 16 bytes each, for each entry. If the Arena cannot hold it, the load stops with StorageFull and gives the Arena back empty.
