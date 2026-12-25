# StarDict and MDict formats: what an importer must handle

Research for [issue #4](https://github.com/vixduong/goldendict-blood/issues/4). Read on 2026-12-25. Everything here comes from reading source and documents. Nothing was built or run.

## Short answer

- **StarDict** is small and documented. An Import needs `.ifo`, `.idx`/`.idx.gz` (32- and 64-bit offsets), `.dict`/`.dict.dz`, `.syn`, both article layouts, converters for XDXF, Pango and PowerWord markup, and resources from `res/`, `res.zip` or `res.rifo`. Because Import reads the whole file once, dictzip random access is not needed: a plain gzip decode is enough.
- **MDict** has no published specification. There are three layouts: 1.x, 2.x and 3.x. The Reference App reads 1.x and 2.x. It has no 3.x branch and no support for registered (record-key encrypted) dictionaries. It does decrypt the key index, whose key is derived from the file itself.
- **Blood** (commit `e51f4ee`) has zlib, gzip, Adler-32, XXH64, UTF-16, ZIP and XML/HTML helpers. It lacks LZO, RIPEMD-128, GB18030/GBK and Big5 decoding, and has no public Salsa20 cipher.
- For 3.x, `idxoffsetbits=64`, `res.rifo` and a few other cases, the Reference App cannot serve as the correctness oracle.

Statements marked **(inferred)** are conclusions drawn from the source, not something the source states.

## Sources

| Short name | Repository and commit |
|---|---|
| GD | [xiaoyifang/goldendict-ng@6cf0a61](https://github.com/xiaoyifang/goldendict-ng/tree/6cf0a61af85696b1b00985f13c436df40e16f444) (the Reference App) |
| SD | [huzheng001/stardict-3@96b96d8](https://github.com/huzheng001/stardict-3/tree/96b96d89eab5f0ad9246c2569a807d6d7982aa84); the format document is `dict/doc/StarDictFileFormat` ("SD-doc") |
| WM | [zhansliu/writemdict@f0240b3](https://github.com/zhansliu/writemdict/tree/f0240b30cabd2f0470d3ee1a0641fc7f8c38dcf5), a writer with a reverse-engineered description of MDict 2.0 |
| PG | [ilius/pyglossary@c45ca7a](https://github.com/ilius/pyglossary/tree/c45ca7a32ca5dea24a739380c33ae10f3e56c7f4), which carries a copy of Xiaoqiang Wang's `readmdict.py` with 3.0 support |
| MU | [liuyug/mdict-utils@64e15b9](https://github.com/liuyug/mdict-utils/tree/64e15b99aca786dbf65e5a2274f85547f8029f2e), a second copy of the same reader |
| dictd | [cheusov/dictd@1e25e7e](https://github.com/cheusov/dictd/tree/1e25e7e93da45fb5f3642ae18cf1c39cddae32fd) |
| Blood | [anomalyco/blood@e51f4ee](https://github.com/anomalyco/blood/tree/e51f4eed19ec2698c0018042f519e39a371e3969) |

The original `readmdict.py` repository on Bitbucket asked for credentials and was not read. PG and MU share an ancestor, so they are not two independent confirmations.

## StarDict

### Files

- A dictionary is `name.ifo`, `name.idx` or `name.idx.gz`, `name.dict` or `name.dict.dz`, and optionally `name.syn` (SD-doc §1). Numbers are big-endian and strings UTF-8 (SD-doc §0).
- GD also accepts `.idx.dz`, `.syn.gz`, `.syn.dz` and some upper-case extensions (GD `src/dict/stardict.cc:1701-1721`).
- Tree dictionaries (`.tdx`) are a separate kind with their own magic line (SD-doc §9). `.oft` and `.clt` files are StarDict caches (SD-doc §5-6) and an importer can ignore them **(inferred)**.

### `.ifo`

- Line 1 is `StarDict's dict ifo file`, then `key=value` lines with `version` first; `version` is `2.4.2` or `3.0.0` (SD-doc §2, §10).
- Keys: `bookname`, `wordcount`, `idxfilesize` (required), `synwordcount` (required with `.syn`), `idxoffsetbits`, `sametypesequence`, `dicttype`, `author`, `email`, `website`, `description` (`<br>` for new lines), `date` (SD-doc §2).
- SD-doc §10 allows blanks around `=` and any line ending. GD matches `key=` literally, so a blank before `=` hides the key, and it tolerates a BOM (GD `stardict.cc:1490-1550`).

### `.idx`, `idxoffsetbits`, `.syn`

- Each `.idx` entry is a NUL-terminated headword (under 256 bytes), then offset and size into `.dict`. The offset is 32 bits, or 64 bits when `idxoffsetbits=64`; the size is always 32 bits. Headwords can repeat (SD-doc §3).
- GD refuses 64-bit offsets (`stardict.cc:1911-1913`). StarDict's own loader also refuses them (SD `lib/src/ifo_file.cpp:236-241`).
- Each `.syn` entry is a NUL-terminated synonym plus a 32-bit **ordinal of an entry in `.idx` file order** (SD-doc §4). Import must keep that order until synonyms are resolved.
- GD ignores `.syn` when `synwordcount` is missing, drops synonyms that look like Babylon leftovers (`/…$…`, `…/…$`) and a lone `-`, and decodes `&#…;` in headwords (`stardict.cc:1777-1845`, `:1970`).

### `.dict.dz` (dictzip)

- dictzip is gzip with a chunk table in the header's extra field, and `gunzip` can decompress it (SD-doc §1; dictd `dictzip/dictzip.1.in`).
- The extra subfield is `RA`: version, chunk length, chunk count, then one compressed size per chunk. Version 1 uses 16-bit fields. GD also reads a version 2 with 32-bit fields (GD `src/dict/utils/dictzip.c:343-412`); dictd's library rejects anything but 1 (`libdictd/data.c:131`). Where version 2 comes from is not determined.
- GD fails to read articles from a `.dict.dz` that is plain gzip without the table (`dictzip.c`, "Cannot seek on pure gzip format files"). A sequential decode reads it, so Import does not need the table **(inferred)**.

### Article layout and types

Without `sametypesequence`, an article is a run of (type byte, data) fields. With it, the type bytes are omitted and the last field has neither its terminating NUL nor its length prefix. Lower-case types are NUL-terminated; upper-case types start with a 32-bit length (SD-doc "sametypesequence", §7).

| Type | Content (SD-doc) | What GD does (`stardict.cc:444-635`) |
|---|---|---|
| `m` | plain UTF-8 text | preformatted HTML |
| `l` | text in a locale encoding | decodes with the system locale |
| `g` | Pango markup | converts to HTML (`:637-925`) |
| `t`, `y` | phonetics, YinBiao/Kana | escaped text |
| `x` | XDXF, with StarDict extensions | converts to HTML (`src/dict/xdxf2html.cc`, 693 lines) |
| `k` | PowerWord XML | custom converter (`:331-439`) |
| `w`, `n` | MediaWiki, WordNet | shows the source, escaped |
| `h` | HTML | rewrites `img`/`script`/`link` paths, `bword://` and scheme-less links, `<audio src>` (`:452-562`) |
| `r` | resource list, one `img:`/`snd:`/`vdo:`/`att:` path per line | builds HTML tags; splits on any whitespace, so a path with a space breaks (`:591-619`) |
| `W`, `P` | embedded WAV, picture | placeholder text only |
| `X` | reserved | |

- XDXF references: `<kref>` becomes a headword link (with `#idref`), `<iref>` an external link, `<rref>` an image or a sound button (GD `xdxf2html.cc:374-411`, `:616-687`).
- GD bug: with `sametypesequence`, it tests the first **data** byte rather than the type letter for upper-case types (`stardict.cc:994`). For a non-last field the byte tested is the first byte of the length prefix. When the test fails, GD stops and drops that field and the rest of the article **(inferred)**.

### Resources

- A `res/` directory next to the `.ifo`, or a database: `res.rifo` (magic `StarDict's storage ifo file`, `filecount`, `ridxfilesize`, `idxoffsetbits`), `res.ridx[.gz]` (path, offset, size) and `res.rdic[.dz]`. One store is shared by all dictionaries in the directory (SD-doc §1, §8; SD `lib/src/lib_res_store.cpp:110-152`).
- GD reads loose `res/` files first, then `res.zip`, `<name>.res.zip` or `res/res.zip` (`stardict.cc:1600-1622`, `:1888-1898`). The zip forms are not in SD-doc.
- A search of GD `src/` for `rifo`, `ridx` and `rdic` finds nothing, so GD has no database support.

### Other GD behaviour that affects comparison

- Any `dicttype` is refused (`stardict.cc:1915-1917`).
- Headwords over 100 characters are cut, and a multi-word headword is also indexed from the start of each later word (`src/dict/btreeidx.hh:292`, `btreeidx.cc:1072-1183`). GD does the word indexing for StarDict only below a configured headword count (`stardict.cc:1976`), and always for MDX (`mdx.cc:1242-1247`).
- An article request uses at most the first 10 matching entries, and ignores alternate forms when there are 100 or more (`stardict.cc:1339-1363`).

## MDict

### Files and header

- `name.mdx` holds headwords and articles; `name.mdd` holds resources as path to bytes (WM `fileformat.md`, "Concepts"). When `name.mdd` exists, GD also loads volumes `name.1.mdd`, `name.2.mdd`, …, stopping at the first gap (GD `src/dict/mdx.cc:1328-1348`).
- Layout: u32 big-endian header length, an XML tag in UTF-16LE, then its Adler-32 stored little-endian (WM "Header Section"; GD `src/dict/mdictparser.cc:287-308`).
- Attributes: `GeneratedByEngineVersion`, `RequiredEngineVersion`, `Encrypted`, `Encoding`, `Format` (`Html` or `Text`), `Title`, `Description`, `CreationDate`, `Compact`/`Compat`, `StyleSheet`, `KeyCaseSensitive`, `DataSourceFormat`, `RegisterBy`, `RegCode` (WM), and `Left2Right`, which GD reads (`mdictparser.cc:369`). The meaning of several is only known to the official client.
- The header is not always valid XML. GD removes control characters and extracts `StyleSheet` with a regex before parsing (`mdictparser.cc:311-328`); PG uses a regex for every attribute (`pyglossary/plugin_lib/readmdict.py:161-167`). A lenient attribute scanner is safer than a strict XML parser **(inferred)**.
- Encodings: UTF-8, UTF-16 (little-endian), GBK, Big5 (WM). GD maps GBK and GB2312 to GB18030 and an empty value to UTF-16LE (`mdictparser.cc:334-340`). `.mdd` paths are UTF-16 before 3.0; `readmdict` reads them as UTF-8 in 3.x (`readmdict.py:401-410`, `:685`).
- A `Title` that is empty or `Title (No HTML code allowed)` is replaced by the file name (`mdictparser.cc:368-383`).

### Versions 1.x and 2.x

| | 1.x (< 2.0) | 2.x |
|---|---|---|
| Numbers | 4 bytes | 8 bytes |
| Key section header | 4 numbers, no checksum | 5 numbers plus Adler-32 |
| Key index | uncompressed; 1-byte string lengths, no terminator | compressed, optionally encrypted; 2-byte lengths, terminated |

Sources: GD `mdictparser.cc:355-450`, `:486-531`; WM `writemdict.py` (`version` `1.2` and `2.0`).

- The file is: header, key section (header, key index, key blocks), record section (counts, per-block compressed and decompressed sizes, record blocks). A key block entry is (record offset, NUL-terminated headword). The offset points into the **concatenation of all decompressed record blocks** (WM "Keyword blocks", "Record section").
- A record has no stored length; it ends where the next one starts. GD computes this per key block, so the last MDX record of each key block runs to the end of its record block (`mdictparser.cc:578-585`, `mdx.cc:1438-1440`). MDX hides this because the text is cut at the first NUL (`src/common/utils.cc:41-44`). For `.mdd`, GD first merges all keys (`mdx.cc:1451-1454`). Import should take the end from the next key across the whole file **(inferred)**.
- Whether a record can span two record blocks is not determined. GD rejects such a resource (`mdx.cc:139-141`).

### Compression

- Each block is: 4-byte type, 4-byte Adler-32, data. Type `00` is stored, `01` LZO1X, `02` zlib (WM "Compression"; GD `mdictparser.cc:198-257`, using `lzo1x_decompress_safe`).
- PG describes LZO as the pre-2.0 compression and zlib as the 2.0+ one (`readmdict.py:32-40`), but WM can write LZO in 2.0 too. Import needs both.
- LZO1X has no published specification. The closest description is the Linux kernel's [`lzo.rst`](https://github.com/torvalds/linux/blob/a79543c10b2022bbe6bc557a4c2f945f3b959e9e/Documentation/staging/lzo.rst).

### Encryption

`Encrypted` is a bit field, 0 to 3 (WM "Header Section"). PG also accepts `No` and `Yes`, reading them as 0 and 1 (`readmdict.py:379-384`). GD converts the value with `toInt()`, so `Yes` becomes 0 (`mdictparser.cc:366`).

**Bit value 2, key index.** The key is RIPEMD-128 of the block's 4 checksum bytes followed by `95 36 00 00`; the cipher is a nibble swap and XOR chain. No user secret is involved (GD `mdictparser.cc:176-196`; WM "Keyword index encryption").

**Bit value 1, registered dictionaries.** The key section's number header is encrypted with Salsa20/8 (zero IV). The key is RIPEMD-128 of the publisher's password. Users receive it encrypted with RIPEMD-128 of their e-mail or device ID, either in a `name.key` file beside the `.mdx` or in the `RegCode` attribute (WM "Keyword header encryption", `writemdict.py:95-131`).

- GD defines the flag but never acts on it (`mdictparser.cc:39-42`, `:428-433`), and contains no Salsa20. A 2.x file of this kind fails the header checksum **(inferred)**.
- PG's comment calls bit 1 "encrypt record block" while its code decrypts the key section header (`readmdict.py:376`, `:479-480`). The code agrees with WM.
- Without a registration code, PG and MU recover 1.x/2.x keys anyway: they skip the number header and search for the start of the key blocks (`_read_keys_brutal`, `readmdict.py:517-561`). Whether the importer should do that is a decision for the owner.

### Version 3.x

The only source read is the `readmdict.py` copy in PG and MU.

- Numbers are 8 bytes and the encoding is forced to UTF-8 (`readmdict.py:401-410`).
- After the header the file is a sequence of typed sections (u32 type, u64 size): record data, record index, key data, key index. A reader needs only key data and record data (`:425-468`, `:576-609`).
- The key data and record data sections each begin with a u32 block count and a u64 total size (`:456-463`, `:584-588`).
- Within those, each block is preceded by u32 decompressed size and u32 compressed size. The block starts with a little-endian info word: low nibble compression (0, 1 LZO, 2 zlib), next nibble encryption (0, 1 the XOR chain, 2 Salsa20/8), next byte the number of encrypted bytes. Then an Adler-32 (`:169-222`).
- A header that does not end in two zero bytes is treated as not UTF-16 (`:358-362`).
- The Adler-32 covers the decrypted, **still compressed** data in 3.x, and the decompressed data before 3.0 (`:201-220`).
- The key comes from the header's `UUID`: XXH64 digests of its two halves, concatenated (`:117-129`). Without a `UUID` it is RIPEMD-128 of the block's checksum bytes (`:178-180`). `python-xxhash` digests are [big-endian bytes](https://github.com/ifduyue/python-xxhash/blob/7320e931f850e63c865a25367549b6558b5b07ed/README.rst).
- PG runs records through the same block decoder for 2.x (`:638`), so the info word's encryption nibble may occur in 2.x record blocks. GD accepts only the three exact type values.
- GD branches only on `version < 2.0` (`mdictparser.cc:355-363`), so it reads a 3.x file as 2.x and fails; `mdx.cc:1380-1382` then skips the dictionary **(inferred)**.

### Article content

- **Redirects.** An article that starts with `@@@LINK=` points to another headword. GD follows it at lookup time, including chains, and includes each article once (`mdx.cc:550-588`). `.mdd` entries can redirect the same way, in UTF-16LE (`mdx.cc:766-781`).
- **Links.** `entry://word#anchor` is a headword link, `entry://#anchor` a jump inside the article, `sound://path` a resource to play (GD `mdx.cc:934-975`; patterns in `src/common/globalregex.cc`). GD also rewrites relative `src`, `srcset`, `data` and stylesheet `href` paths, turns `//host` into `https://host`, renames `html`/`head`/`body` tags, and scopes CSS to the dictionary (`mdx.cc:889-1215`).
- **Stylesheet markers.** With a `StyleSheet` attribute, `` `N` `` in the text stands for a prefix/suffix pair; the attribute is triples of lines (number, prefix, suffix) (`mdictparser.cc:342-353`, `:600-636`).
- **CSS and JavaScript** arrive as `.mdd` entries or inline. GD serves external scripts and leaves inline ones in place (`mdx.cc:989-1002`), so the Article renderer has to decide whether to run dictionary JavaScript. CSS may be UTF-16; GD checks for a BOM, then valid UTF-8, then the dictionary encoding (`mdx.cc:648-677`).
- **Resource names.** `.mdd` paths look like `\image.png`. GD turns `/` into `\`, adds the leading `\`, lets a loose file in the dictionary's folder win over `.mdd` (`mdx.cc:1216-1239`), and matches without regard to case (`src/dict/btreeidx.cc:65-103`, `:899-933`).
- **Headword matching** in GD goes through Folding (NFKD, no marks, punctuation or whitespace, case folded), then a stricter filter (`src/common/folding.cc:21-41`, `btreeidx.cc:899-933`). Redirect targets are resolved this way too. `đ` has no Unicode decomposition and the case-folding table only maps `Đ` to `đ` (`src/common/inc_case_folding.hh`), so in GD the query `tu dien` would not match `từ điển` **(inferred)**, unlike the example under Folding in `GLOSSARY.md`.

## Input is untrusted

Sizes and offsets come from the file, so every allocation and slice needs a bound. Resource names come from article text: GD joins them to a directory path (`mdx.cc:1230`, `stardict.cc:1613`), and an importer that does the same, or extracts a zip or database to disk, must reject `..` and absolute paths **(inferred)**.

## Primitives in Blood at e51f4ee

Checked by reading and `git grep`, not by compiling. Blood's README calls it early pre-alpha and its cryptography unaudited.

| Primitive | Needed for | Status | Path |
|---|---|---|---|
| zlib inflate, Adler-32 | MDict blocks, header | present | `std/compress/deflate.blood:164`, `:427` |
| gzip (multi-member, skips extra field) | `.dict.dz`, `.idx.gz`, `.ridx.gz` | present | `std/compress/gzip/oneshot.blood:10-24`, `:341` |
| ZIP | `res.zip` | present | `pkg/zip/` |
| XML scanner, HTML entities | XDXF, PowerWord, entities | present | `pkg/xml/`, `pkg/html/` |
| Big-endian loads | all headers | present | `std/bytes.blood:2327-2357` |
| UTF-16 to UTF-8 | MDict header, keys, text | present; takes `u16` units, so bytes must be loaded first | `std/utf16.blood:654`, `std/bytes.blood:2315` |
| XXH64 | MDict 3.x key | present; returns `u64`, so match the big-endian digest | `std/hash.blood:2284` |
| Salsa20/8 | registered MDict, 3.x | **partial**: only a private scrypt core, no stream cipher | `std/crypto/scrypt.blood:211` |
| LZO1X decompress | MDict blocks | **missing** | |
| RIPEMD-128 | MDict key index, registration | **missing** | |
| GB18030/GBK, Big5 | MDict text | **missing** (`apps/bgrep/README.md:121` rejects them); Windows-1252 exists | `std/text.blood:1423` |

- The `std` deflate and gzip defaults cap output at 64 MiB (`deflate.blood:12`, `gzip.blood:23`). Large dictionaries need a higher `max_out` or the streaming decoder.
- The map requires the core to be 100% Blood, so system `iconv` or liblzo through FFI would need that decision changed. LZO1X, RIPEMD-128, Salsa20 and two decoding tables would be written in Blood. GD's `src/dict/utils/ripemd.cc` is GPLv3 and can be ported from.

## Not determined

- How common 3.x, LZO, registered, GBK or Big5 files are. Testing on the owner's own Source Dictionaries would settle what to build first.
- What the official MDict client does with `Compact`, `KeyCaseSensitive` and `DataSourceFormat`.
- Whether `readmdict`'s 3.x handling is complete and correct. No real 3.x file, or any other real dictionary file, was examined.
- Which encoding a StarDict `l` field uses; the file does not say.
- Where dictzip version 2 comes from.
