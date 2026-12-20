# TOML · current scope

The original [plan](evidence/archive/TODO.md) is preserved. The current subset
supports bare and quoted keys, single-line strings, decimal integers, Booleans
and comments, with explicit Arena ownership and a separate candidate for safe
reload. It is not full TOML 1.0.

- [x] Exercise fragmented input, duplicate-key positions, output refusal,
  retained values, bounds, independent mutations and private-file loading.
- [x] Verify the local capsule and installed consumer with a cold frozen restore.
- [ ] Defer dotted keys, tables, arrays, multiline strings, floats and date/time
  syntax until individually scoped and tested against versioned conformance
  fixtures. Keep configuration defaults and environment policy outside TOML.
