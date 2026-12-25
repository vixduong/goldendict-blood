# Library storage: bsqlite, kv, or a custom file format

Research for [issue #3](https://github.com/vixduong/goldendict-blood/issues/3). Date: 2026-12-25.

Source read: [anomalyco/blood](https://github.com/anomalyco/blood) at commit `e51f4eed19ec2698c0018042f519e39a371e3969`. Nothing was built or run, so no number here was measured by this research.

Each claim is marked **[source]** (read in the code at that commit), **[readme]** (stated in a README or doc comment, implementation not traced) or **[inferred]**.

## Short answer

`pkg/bsqlite` is the strongest candidate, with one database file per Dictionary, opened read-only. It needs the least code on top: a read-only open reads the header and schema, and an ordered range on a `WITHOUT ROWID` primary key has a path that stops at `LIMIT`. Folding, compression of Article bodies, merging results across Dictionaries and close matches have to be written for every candidate.

Whether it meets the targets (50 ms per keystroke, 1 s cold start, at 5 million Headwords) is not determined: no published bsqlite numbers were found and nothing was measured. A custom immutable file is the fallback if the measurements at the end fail. `pkg/kv` fits this workload least well.

## bsqlite

A SQLite 3 reader and writer written in Blood, no FFI and no `unsafe` **[readme]**. Package capabilities: `.Clock, .Fs, .Stdio` ([pkg/bsqlite/package.blood#L6](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/package.blood#L6)) **[source]**.

### Fit

- **Opening.** `Database.open` acquires the pager as a reader and loads the schema catalog ([pkg/bsqlite/database.blood#L27](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/database.blood#L27), [pkg/bsqlite/storage/pager/sidecars.blood#L542](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/pager/sidecars.blood#L542), [pkg/bsqlite/session/control.blood#L96](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/session/control.blood#L96), [pkg/bsqlite/storage/admit/catalog.blood#L1026](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/admit/catalog.blood#L1026)). For a rollback-journal file with no `-journal` or `-wal` beside it, the acquire stats and locks the files and reads the database header; nothing walks the tables ([pkg/bsqlite/storage/pager/sidecars.blood#L516](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/pager/sidecars.blood#L516), [pkg/bsqlite/storage/snapshot_guard.blood#L30](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/snapshot_guard.blood#L30), [pkg/bsqlite/storage/pager.blood#L1033](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/pager.blood#L1033), [pkg/bsqlite/storage/snapshot_guard.blood#L75](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/snapshot_guard.blood#L75)) **[source]**. So open cost depends on the schema, not on the file size.
- **Writer open is different.** Opening an existing file for writing first proves the whole snapshot (B-tree and freelist walk) unless the `_trusted` variant is used ([pkg/bsqlite/session/control.blood#L153](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/session/control.blood#L153)) **[source]**. A new file skips this.
- **Prefix lookup.** The planner narrows a `WITHOUT ROWID` primary key by range, and when `ORDER BY` follows the key and there is a `LIMIT`, the scan stops after that many rows ([pkg/bsqlite/query/index/access.blood#L225](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/index/access.blood#L225), [pkg/bsqlite/query/exec.blood#L793](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/exec.blood#L793), [pkg/bsqlite/query/index/seek.blood#L841](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/index/seek.blood#L841), [pkg/bsqlite/query/index/seek.blood#L822](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/index/seek.blood#L822)) **[source]**. The conditions include: one table, the whole `WHERE` enforced by the index, a `LIMIT`, no `DISTINCT`, grouping or aggregates. A test checks that page requests grow with tree depth rather than table size, for a literal and a parameterised equality prefix, an unfiltered `ORDER BY` and a secondary index ([pkg/bsqlite/index_scan_perf_tests.blood#L1029](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/index_scan_perf_tests.blood#L1029)) **[source]**. Its range cases check results only, so early stop on a range, which is what Suggestions need, was traced in the planner but no page-count test for it was seen.
- A two-sided range with bound parameters (`folded >= ?1 AND folded < ?2`) is the shape the app would use. Range bounds accept parameters ([pkg/bsqlite/query/index.blood#L454](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/index.blood#L454)) **[source]**, but no test of exactly this shape was found. That it stops early is **[inferred]**; confirm it by counting rows and page reads.
- The streaming plan for prepared statements refuses any `ORDER BY` ([pkg/bsqlite/session/pull.blood#L505](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/session/pull.blood#L505)) **[source]**. `Database.query_params` takes the path tested above. Whether a prepared `Statement` with `ORDER BY ... LIMIT` also stops early is not determined.
- **Do not use `LIKE 'abc%'`.** The index is used for `LIKE` only on `NOCASE` text keys, and it then makes a second pass for blobs, which disables the ordered early stop ([pkg/bsqlite/query/index.blood#L564](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/index.blood#L564), [pkg/bsqlite/query/index.blood#L45](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/index.blood#L45), [pkg/bsqlite/query/exec.blood#L793](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/query/exec.blood#L793)) **[source]**.
- **Article bodies** are fetched by integer primary key. Records that have to be buffered are capped at 64 MiB; the source says bare columns stream ([pkg/bsqlite/tree/btree.blood#L9](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/tree/btree.blood#L9), [pkg/bsqlite/tree/btree.blood#L8](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/tree/btree.blood#L8)) **[source]**, and a benchmark query selects a 96 MiB body ([pkg/bsqlite/oracle/bench_acid_README.md#L53](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/oracle/bench_acid_README.md#L53)) **[readme]**. No incremental blob API was found, and `query_params` returns the rows as a `RowSet`, so through it a body is materialised whole ([pkg/bsqlite/database.blood#L730](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/database.blood#L730)) **[inferred]**.
- **Memory.** There is no memory mapping of pages: `PRAGMA mmap_size` always answers 0 ([pkg/bsqlite/session/pragma.blood#L158](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/session/pragma.blood#L158)) **[source]**. The default page cache is 8 MiB per reader connection, settable up to 32,768 pages, and frames are allocated as used ([pkg/bsqlite/storage/pager.blood#L834](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/pager.blood#L834), [pkg/bsqlite/session/pragma.blood#L377](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/session/pragma.blood#L377), [pkg/bsqlite/storage/pool.blood#L112](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/pool.blood#L112)) **[source]**.

### To build on top

Schema, a proposal that has not been run:

```sql
CREATE TABLE headword(folded TEXT NOT NULL, seq INTEGER NOT NULL, headword TEXT NOT NULL,
                      article INTEGER NOT NULL, PRIMARY KEY(folded, seq)) WITHOUT ROWID;
CREATE TABLE article(id INTEGER PRIMARY KEY, body BLOB NOT NULL);

SELECT headword, article FROM headword
 WHERE folded >= ?1 AND folded < ?2 ORDER BY folded, seq LIMIT 50;
```

`?1` is the folded query and `?2` the smallest string that sorts after every string with that prefix (the last character incremented).

- The Folding of each Headword is computed at Import and stored; the query is folded the same way. The default binary collation then does the prefix match.
- Zstandard compression of Article bodies in the app (see [Compression](#compression)).
- One lookup per Dictionary in the Dictionary Group and a merge of the sorted results. `ATTACH` is unsupported, so one statement cannot span files ([pkg/bsqlite/README.md#L48](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/README.md#L48)) **[readme]**.

### One file per Dictionary or one shared file

One per Dictionary is suggested **[inferred]**: removing or re-importing a Dictionary is a file delete or rename, each Import writes a new file and so avoids the full writer-open walk, and a Dictionary Group only touches its own files. The cost is up to 50 seeks and a merge per keystroke, which has to be measured. At the default 8 MiB per reader, 50 open connections can grow to about 400 MiB of page cache; `PRAGMA cache_size` lowers it ([pkg/bsqlite/storage/pager.blood#L834](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/storage/pager.blood#L834), [pkg/bsqlite/session/pragma.blood#L377](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/session/pragma.blood#L377)).

### Known limits

- Journal modes are `delete` and `wal` ([pkg/bsqlite/session/pragma.blood#L74](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/session/pragma.blood#L74)) **[source]**. In WAL mode one generation is capped at 262,144 frames (1 GiB at 4 KiB pages); `delete` mode has no such limit ([pkg/bsqlite/README.md#L60](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/README.md#L60)) **[readme]**. Build the Library in `delete` mode, which also leaves no log to scan at open.
- Key-order inserts get a special page split for table leaves and secondary index leaves only ([pkg/bsqlite/tree/balance.blood#L440](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/tree/balance.blood#L440)) **[source]**. A `WITHOUT ROWID` primary tree is neither, so the proposed `headword` table may end up with less full pages **[inferred]**. The alternative to measure is a rowid table with `CREATE INDEX` after loading ([pkg/bsqlite/index_build_tests.blood#L1](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/index_build_tests.blood#L1)).
- Unsupported SQL includes `ANALYZE`, `EXPLAIN`, `ATTACH`, `WITH RECURSIVE` and custom collations ([pkg/bsqlite/README.md#L48](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/README.md#L48)) **[readme]**.
- FTS5 exists but rejects `prefix=` ([pkg/bsqlite/README.md#L48](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/README.md#L48)) **[readme]**. The design above does not use FTS.
- The default `open` uses an all-zero hash key; `open_with_key` is the documented choice for untrusted data ([pkg/bsqlite/database.blood#L27](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/database.blood#L27)) **[source]**. Library content comes from third-party files.

### Benchmarks and maturity

The repo has harnesses comparing bsqlite with SQLite ([bench/bsqlite/README.md#L3](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/bench/bsqlite/README.md#L3)), but no result files for them are committed at this commit **[source]**, and their fixtures are far smaller than 5 million rows **[readme]**. It has a large test suite (about 1,700 `test` blocks) and is not marked *early* in `pkg/README.md` **[source]**. Blood as a whole is early pre-alpha with no backward compatibility ([README.md#L20](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/README.md#L20)) **[readme]**.

## kv

An LSM key-value store in Blood: write-ahead log, memtable, immutable tables, separate blob files **[readme]**. Capability `.Fs` ([pkg/kv/package.blood#L6](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/package.blood#L6)) **[source]**.

### Fit

- **Prefix scan.** `scan_prefix_each_while` streams borrowed key and value views and stops when the callback returns false; it first seeks in every table that intersects the range ([pkg/kv/README.md#L11](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/README.md#L11)) **[readme]**. This suits Suggestions.
- **Opening.** Every open takes an exclusive lock on the directory ([pkg/kv/db/open.blood#L7](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/db/open.blood#L7), [pkg/kv/db.blood#L332](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/db.blood#L332), [pkg/kv/db.blood#L590](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/db.blood#L590)) **[source]**. No read-only open appears in the API ([pkg/kv/README.md#L29](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/README.md#L29)) **[inferred]**. Open reads each table's footer, filter and index and checks them; `VerifyMode.Full` also hashes whole files ([pkg/kv/db/open.blood#L83](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/db/open.blood#L83), [pkg/kv/sst.blood#L74](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/sst.blood#L74), [pkg/kv/sst/index.blood#L259](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/sst/index.blood#L259)) **[source]**. The default is `Fast` ([pkg/kv/config.blood#L22](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/config.blood#L22)) **[source]**. Cost therefore grows with the number of blocks **[inferred]**. The write-ahead log is also replayed.
- **Memory mapping.** `open_mapped` maps tables and blob files read-only ([pkg/kv/db.blood#L590](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/db.blood#L590)) **[source]**. Uncompressed blocks are parsed in place ([pkg/kv/README.md#L8](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/README.md#L8)) **[readme]**.
- **Compression.** Codecs are none and Zstandard; level 3 and deeper are written with Zstandard ([pkg/kv/types.blood#L58](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/types.blood#L58), [pkg/kv/config.blood#L199](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/config.blood#L199)) **[source]**. Values of 1 KiB or more go to blob files by default ([pkg/kv/README.md#L9](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/README.md#L9)) **[readme]**, and `blob.blood` contains no compression ([pkg/kv/blob.blood#L1](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/blob.blood#L1)) **[source]**, so most Article bodies would need compressing by the app.
- **Bulk load.** No sorted-ingest call appears in the API: writes go through the log and memtable (16 MiB default), then compaction ([pkg/kv/README.md#L29](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/README.md#L29), [pkg/kv/config.blood#L22](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/config.blood#L22)) **[inferred]**. Import would pay for rewriting data that is written once.
- **Footprint.** Not determined.

### To build on top

Key layout (folded Headword plus a sequence number), Article ids, compression, Folding, merging and close matches. MVCC, snapshots, deletes and compaction are machinery this workload does not use.

### Known limits, benchmarks, maturity

Keys up to 65,535 bytes, one writer per directory ([pkg/kv/README.md#L40](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/kv/README.md#L40)) **[readme]**. No kv benchmark was found in `bench/` or `pkg/kv` at this commit **[source]**. It has about 180 `test` blocks, including crash and fault tests, and is not marked *early* **[source]**.

## Custom immutable file per Dictionary

Sorted key blocks plus compressed Article blocks, memory-mapped.

### What exists

- **mmap.** `std.sys.Fs.mmap_ro_fd` returns a linear `std.ReadMap` with a zero-copy `view_of` and `advise` ([std/sys/fs.blood#L268](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/sys/fs.blood#L268), [std/mem/mmap_table.blood#L29](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/mem/mmap_table.blood#L29), [std/mem/mmap_table.blood#L62](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/mem/mmap_table.blood#L62)) **[source]**. On macOS and Linux it is `mmap` with `PROT_READ | MAP_PRIVATE` ([std/rt/libc.blood#L128](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/rt/libc.blood#L128)) **[source]**. Truncating a mapped file can raise `SIGBUS` ([std/rt/libc.blood#L125](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/rt/libc.blood#L125)) **[source]**, so replace files by writing a new one and renaming.
- **`std.MmapTable`** is a mapped sorted table with an O(1) open ([std/mem/mmap_table.blood#L1](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/mem/mmap_table.blood#L1)) **[source]**. Its keys are fixed at 32 bytes, so it is a model to copy, not usable for Headwords.
- **`pkg/trie`** is an in-memory radix trie ([pkg/trie/radix.blood#L109](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/trie/radix.blood#L109), [pkg/trie/README.md#L40](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/trie/README.md#L40)) **[source]**. No serialisation or mapped form was found, so it would be rebuilt at every start, which works against the 1 s cold start **[inferred]**. It is marked *early* ([pkg/README.md#L82](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/README.md#L82)).
- **`pkg/cache`** provides bounded LRU and TinyLFU caches, which could hold decompressed blocks. It is marked *early* and is not HashDoS resistant ([pkg/README.md#L82](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/README.md#L82), [pkg/cache/README.md#L40](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/cache/README.md#L40)) **[readme]**.
- **`pkg/fuzzy`** adds nothing to the file format; see [Close matches](#close-matches).

### To build

Format and version header, writer with an external sort (5 million keys), block index and binary search, block compression, checksums and bounds checks on read, atomic replace, and tests for corrupt input. Cold start could be close to 50 opens and maps, and lookups could read keys without copying **[inferred]**. This is the most code, and all of it is the app's to debug.

### Benchmarks and maturity

None exists for a format that has not been written.

## Compression

Applies to all three candidates.

- `std.compress.zstd` is a Zstandard encoder and decoder in Blood ([std/compress/zstd.blood#L1](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/compress/zstd.blood#L1)) **[readme]**. Encoder options are window size (10 to 23), checksum and content size; there is no compression level ([std/compress/zstd.blood#L47](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/compress/zstd.blood#L47)) **[source]**.
- Encoding and decoding accept a dictionary, formatted or raw content ([std/compress/zstd.blood#L1](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/compress/zstd.blood#L1), [std/compress/zstd/encode.blood#L311](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/compress/zstd/encode.blood#L311)) **[source]**. No dictionary trainer was found in `std/compress`.
- The decoder's defaults cap output at 64 MiB and the window at 8 MiB ([std/compress/zstd.blood#L70](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/compress/zstd.blood#L70)) **[source]**.
- Published numbers are for Linux x86-64 on a 4 MiB fixture: decode 627 MB/s, encode 52 MB/s ([bench/compress/results/linux-x86_64.tsv#L3](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/bench/compress/results/linux-x86_64.tsv#L3), [bench/compress/README.md#L75](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/bench/compress/README.md#L75)) **[source]**. The encoder's output was 1,494,940 bytes, against 1,214,333 bytes for the frame being decoded. These do not transfer to macOS arm64 or to small per-Article frames.
- Small Articles compress poorly one by one. Grouping several into a block, or using a shared dictionary, is worth measuring **[inferred]**.

## Close matches

None of the three engines finds near-miss spellings.

- `pkg/fuzzy` is an fzf-style subsequence matcher ([pkg/fuzzy/README.md#L58](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/fuzzy/README.md#L58), [pkg/fuzzy/fuzzy.blood#L969](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/fuzzy/fuzzy.blood#L969)) **[source]**. A query with a substituted or swapped letter is not a subsequence of the right Headword, so it will not find it **[inferred]**.
- `std.text.damerau_levenshtein` exists, with a distance cap ([std/text.blood#L1496](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/text.blood#L1496)) **[source]**. It compares bytes, not characters. The app still has to produce a small candidate set (for example by neighbouring prefixes or an n-gram index); scoring 5 million Headwords per query was not evaluated.

## Folding

- `std.text.fold_char` does simple case folding ([std/unicode.blood#L321](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/std/unicode.blood#L321)) **[source]**. No public Unicode decomposition or diacritic-removal function was found in `std` or `pkg`; the table inside bsqlite's FTS5 is private ([pkg/bsqlite/fts5/fts5.blood#L405](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/pkg/bsqlite/fts5/fts5.blood#L405)) **[source]**.
- `đ` (U+0111) has no Unicode decomposition ([UnicodeData.txt](https://www.unicode.org/Public/UCD/latest/ucd/UnicodeData.txt)), so removing combining marks does not turn it into `d`. `tu dien` matching `từ điển` needs an explicit mapping.

## What to measure to confirm bsqlite

On the target Mac, with a pinned Blood version (the README lists macOS 15+ on Apple Silicon ([README.md#L57](https://github.com/anomalyco/blood/blob/e51f4eed19ec2698c0018042f519e39a371e3969/README.md#L57))), and a Library of 50 Dictionaries and 5 million Headwords:

1. Cold start: 50 read-only opens plus the first lookup, with a cold OS page cache. Target under 1 s.
2. Suggestions: p50 and p99 per keystroke for prefixes of 1, 2 and 5 characters, across all 50 files including the merge, cold and warm. Target under 50 ms. Record page reads to confirm that `LIMIT` stops the scan.
3. The same query through a prepared `Statement` and through `query_params`.
4. Article fetch including decompression, for typical and largest Articles.
5. Import time of the largest Source Dictionary, inserting in key order and unordered, into the `WITHOUT ROWID` table and into a rowid table indexed after loading.
6. Library size on disk against Source Dictionary size, per-Article against grouped compression.
7. Peak memory after many lookups across all Dictionaries.

If 1 or 2 fails and page cache settings do not fix it, prototype the custom file and run the same measurements.

## Not determined

- Any timing or size at this scale, for any candidate.
- Insert and Import throughput for bsqlite and kv, and how full `WITHOUT ROWID` pages are after a key-order load.
- Whether a prepared statement with `ORDER BY ... LIMIT` stops early.
- Whether connections can be queried from several threads in parallel.
- Candidate generation for close matches.
