# TOML 0.1.0 qualification

**Technically accepted by Astra · 2026-12-20 UTC.** I verified the documented subset, duplicate locations, stale handles, typed lookup failures and preservation of the previous document on failed reload. All six mutation runs reached their intended checks and the integrated file test ended with zero live records. The clean and cold consumers matched. [Accepted capsule and integration checks](evidence/stream/accepted/). Publication requires separate authorization.

This candidate implements a
bounded settings subset, not full TOML 1.0. It depends on exact published
`@oberon/stdlib =1.0.0` and uses approved first-party MIT. Publication requires
separate authorization. The original [plan](evidence/archive/TODO.md) and
[baseline inventory](evidence/archive/inputs.sha256) are preserved. A text
scan of source and tests found no third-party notices; it is not a complete
provenance audit.

Terra runner authored implementation and the self client. Terra dist authored
the independent consumers, private-file fixture, automation and distribution.
Astra independently reviewed and ran the observations below on Victus Linux
x86-64. Published Oberon 1.0.0+build-371 executable SHA-256 is
`1ad0fb64d32d69ad56d1055f87935aae6462aa99c4d7b04912b751e0f1f65c1f`;
Bosun and Captain are 1.0.1+build-1029 and Gritpack is 1.2.91+build-1356.
Debug and optimized profiles use one compiler and allocating heap. Local logs
are unsigned.

## Consumers and promises

The [installed caller](examples/Main.ob) feeds a split `port = 8080` line,
finishes, overwrites input and scratch, reads the retained integer and releases
the arena. The independent [file caller](examples/file/Main.ob) loads an actual
settings file over the 256-byte LoadFile read buffer, reads a string containing
`#`, attempts a duplicate-key replacement in a separate arena, checks original
and duplicate lines 1 and 3, then verifies the first document remains readable.
The [fixture](tests/file-fixture.sh) creates a private scratch child containing
5,000 comment lines and removes it after execution. Both profiles passed with
zero live heap records.

The [self client](tests/src/Main.ob) covers split CRLF, duplicate location and
prior location, escaped equivalent keys, invalid UTF-8, malformed escapes,
syntax versus unsupported values, exact and one-past limits, missing/wrong
type, short output, stale arena and failed-load rollback. Failed candidate
loads reset only their exclusive arena; a prior good document remains in its
own arena. Callers must keep each reader, document and arena matched.

## Mutation and replay

Astra ran self, private-file, three isolated implementation defects, wrong
expectation and restored self in debug and optimized profiles. All six product
mutations reached their intended self-client assertions; wrong reached line 39
and is a runner control, not product detection. Clean and restored passed.
[Results](evidence/stream/results.json), [wrong patch](evidence/wrong-oracle.diff),
source diffs, gate JSON and logs identify each executable and observation.
A build error does not count as detection.

| Fault | Self-client line | Protected behavior |
|---|---:|---|
| duplicate | 93 | Duplicate after split input is rejected |
| premature | 85 | Lookup before Finish preserves output and reports InvalidState |
| escaped-key | 127 | Equivalent escaped quoted key is detected as duplicate |

The README documents `bosun test` and `bosun mutate`. Use a fresh scratch and
one Victus gate unit per command; surround each fault with passing self runs.
The file fixture needs filesystem access only to its fresh scratch child.

## Local installation

The final capsule SHA-256 is
`7c12dcfdf5a1aa59c14c49644d84e94b6d92785abc67ab538765f3e0962fd510`.
An initial installation failed because an empty source directory was not
included in the packed capsule and the directory comparison rejected it.
That failed [log](evidence/stream/toml.install.log) is retained; the runner
removed the empty directory and Astra reran final checks. The capsule digest
was identical because that empty directory was never packed; later changes
were confined to tests.
Clean install and frozen restore through a read-only local hub passed 19 and
16 steps, fetching each of TOML and pinned stdlib once per run. The installed
files, locks and executables matched. Both examples returned zero with zero
live records and executable SHA-256
`11501861dc1514bdf558e84d9354b4a12a4f2da6cf1e8ef7eb7d70cdf9312c89`.
The final [consumer lock](evidence/stream/consumer.lock) SHA-256 is
`c7a3072ba40e4374dd1424ce5566041f0c66a38649a70aa69ef55774f7290728`.
The [input inventory](evidence/stream/inputs.sha256) covers source, tests,
examples, Bosun, manifest, README and license; evidence and this record are
excluded. Local fixture results do not establish public registry availability.

## Pattern disposition

Reuses [keep on escape](../oberon-ecosystem/patterns/lifetimes.md#4-keep-on-escape)
for retained keys and strings and [clone before publication](../oberon-ecosystem/patterns/owners.md#9-clone-before-publication)
as a separate-candidate reload discipline. The installed and file consumers
check retained input and an unchanged prior document after failed replacement.
No new handbook entry is proposed.
