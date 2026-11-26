# Autosave stall fix: design (draft, 2026-11-26)

**Goal:** shorten the 125-140 ms autosave freeze without changing the saved bytes. Evidence is in docs/findings.md:
"Autosave Gantt" and "Inside the autosave".

**The critical path today** (8 of 8 saves):

| Phase | Duration | What dominates |
|---|---|---|
| 1, parallel pre-save | 61-67 ms | `gameCommunitySystem::OnBeforeGameSave`; 97 % of it is shifting sorted-array elements by deep copy |
| 2, serial write on one thread | 62-70 ms | ~2/3 of the stream writes is inline LZ4 compression of each 256 KB chunk |

## Fix A: Community pre-save, shift by move instead of deep copy

**Where:**
- `0x2bd3500` (open gap at an index) calls the shift loop `0x242ae70`.
- The shift loop copy-assigns each 0x48-byte value (`0x408014`).
- That deep-copies three dynamic arrays per element (`0x1ed5b4`: allocate a temporary, copy, free).

**Change:** replace the gap-open `0x2bd3500` for this container. Grow the array as the original does (`0x140c2d2e4`), memmove the records [index, size-1) up by one, then **zero** the record at index. The original destroys it there (`0x140407f90`), which after a move would free arrays that now belong to the next record. The caller `0x2bd3434` then memsets and constructs the new record at index, exactly as before.
- **Checked in the decompiled code:** a record is four heap containers ({ptr, cap/size}: three DynArrays plus one {ptr, u32, u32} buffer) and plain fields. The empty-state pointer is a shared static, and nothing points back into the record. It is safe to relocate.
- Original approach, kept for reference: Each element is three DynArray headers plus plain fields, so a "move" is a memmove of the 0x48-byte records into the gap. The arrays' heap pointers move with their owners, and nothing is allocated or freed.
- **Condition:** the element's DynArrays must have no back-pointers to their owner. Check in the disassembly of `0x408014` / `0x1ed5b4` and the destructor; the DynArray layout is `{ptr, capacity, size}` per the SDK.

**Hook:** a RED4ext detour on `0x2bd3500`, the gap-open of this container type only. The function is hash-addressed through the CDPR address DB (fn#hash of 0x2bd3500), so the hook survives patches if CDPR keeps the hash.

**Expected:** phase 1 drops from ~62 ms to Stats' ~44 ms (Stats becomes the straggler); Community itself near zero. **Saves about 18 ms.**

**Risk:** low-medium. A wrong move corrupts the community snapshot. The validation below catches it in the saved bytes.

## Fix B: phase 2, LZ4 out of the serial path (updated after reading the writer)

**The save writer, as decompiled:**

| Function | What it does |
|---|---|
| `0x2fcd418` | Header: "VASC", save version, game version, game-def path, timestamp, archive version 0xc3 (195) |
| `0x2fcd4f4` | Stream `Write` -> buffered write `0x2fef008` (memcpy into the 256 KB chunk buffer) |
| `0x2feeeb4` | Chunk flush. Compresses the chunk now (codec dispatcher `0x22ccc80`, case 6 = LZ4 -> `0x22cdb40`), takes the underlying stream position (vtable +0x18), records {offset, compressed size, raw size} (`0x2be2a18`), writes the compressed bytes at once (vtable +0x10) |
| `0x2feedf4` | Finaliser. Flushes the last chunk, remembers the end, seeks to the reserved table slot (this+0xb8), writes "FZLC", the count (this+0xd4) and the 12-byte entries (this+200), seeks back to the end |
| `0x2fcd394` | Node table + trailer: "EDON", nodes, offset, "ENOD" |

Each chunk's offset depends on the compressed sizes of all earlier chunks, but the table is written only at the end. So the work can be reordered without changing a byte:

1. **Hook the flush:** copy the raw chunk into a pending list, update the buffered-write state exactly as the original does, and write nothing yet.
2. **Hook the finaliser:** compress all pending chunks in parallel on N threads. Then, in the original order, take the position, record the entry and write the compressed bytes, as the original flush does. Then run the original finaliser body (the table write).

**Open points:**
- Which LZ4 call to use on the worker threads. Option 1: the game's own LZ4 core (`0x2f57eac`) with a thread-local state and our own output buffer, keeping the game's allocator (this+0x70) off the worker threads. Option 2: lz4.c (BSD) at the same settings. Either way, byte identity against the original is the acceptance test.
- Whether anything reads the underlying stream position between flushes (it would see a different value). The header and node writers run before and after the chunk stream; to be checked in the callers.
- Memory: one raw copy of every chunk until the end, ~17 MB.

**Expected:** phase 2's LZ4 share (~2/3 of the stream writes, ~30-35 ms) becomes ~5 ms on 8 cores, though not overlapped with serialisation. **Saves about 25-30 ms.**
## Combined

~125-140 ms becomes ~70-80 ms. Going further would need Stats' pre-save (44 ms) and Persistency's per-record writes; next round.

## Validation (before any hook is used on a real save)

1. **Byte identity:**
   - Force N saves with the hook off and N with it on, from the same loaded save and spot.
   - Compare the raw payload node by node (save-nodes.ps1, extended to decompress the LZ4 chunks) and the compressed chunks byte by byte.
   - The timestamp and metadata nodes are expected to differ; everything else must match exactly.
2. **Round trip:** save -> load -> save in dynamic states (mid-quest, mid-combat, just after looting, while driving). Compare the same way.
3. **Stress:** force a save every 5-10 s for 10 minutes while the world changes. No crash, no corrupted chunk (every LZ4 chunk decompresses to its declared size).
4. **Timing:** the Gantt run (sweep.ps1 -SaveStall -Stall -SaveTrace) shows both phases shorter.
5. **Safety:** both hooks have a kill switch (a file flag, read at load). Only rotating autosave slots are written during tests; manual saves are never touched.

## Hook targets (CDPR address DB hashes, resolved at load through RED4ext, never hard-coded addresses)

| Role | RVA (2.5) | DB hash |
|---|---|---|
| chunk flush (B, detour) | 0x2feeeb4 | 2790265091 |
| compressing-stream finaliser (B, detour) | 0x2feedf4 | 462622170 |
| LZ4 compress core (B, called on workers; reentrant, state on the stack) | 0x2f57eac | 470287526 |
| LZ4 compress bound (B) | 0x2f57f20 | 954926750 |
| chunk-table entry push (B, called on the save thread) | 0x2be2a18 | 2154699759 |
| stream Write (reference) | 0x2fcd4f4 | 57543930 |
| sorted-array gap-open (A, detour) | 0x2bd3500 | 1157577262 |
| array grow (A, called) | 0xc2d2e4 | 2189958280 |

## Validation, sharpened

Two saves taken at different times never match byte for byte, because the world moves (PersistencySystem2 grows ~1 KB per save). So:

- **Fix B: in-process shadow checks.**
  - Each worker-compressed chunk is decompressed and compared with its raw copy.
  - In shadow mode the game's sequential path also runs, and its chunk bytes and sizes are compared with ours.
  - Offsets must be contiguous: entry k = entry k-1 + size k-1, and the first entry = the end of the table slot. save-nodes.ps1 already checks this.
- **Fix A: same-state comparison.**
  - Load the same save and force a save within seconds, with the hook off and then on, several times each.
  - Compare the CommunitySystem node's raw bytes. That needs LZ4 decompression in save-nodes.ps1 (a block decoder, ~50 lines).
  - Pass condition: the hook-on bytes fall inside the hook-off set, which shows the spread between identical-state saves.