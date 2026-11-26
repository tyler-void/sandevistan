<#
  Size breakdown of a Cyberpunk 2077 save (sav.dat) by node, i.e. by the game system that wrote it. Read-only.

  Layout read from the file and checked for self-consistency below (it must hold exactly, or the script stops):
    header  "VASC" ...; chunk table "FZLC" u32 count, then count x { u32 fileOffset, u32 compressedSize, u32 rawSize }
            (chunk i+1 starts where chunk i ends)
    trailer last 8 bytes: u32 nodeTableFileOffset, "ENOD"
    node table at nodeTableFileOffset: "EDON", VLQ count, then count x { VLQ-prefixed name, i32 next, i32 child,
            u32 offset (in uncompressed space), u32 size }
  VLQ (RED engine compressed int): byte0 bit7 = sign, bit6 = more, low 6 bits; next bytes bit7 = more, low 7 bits.
  Names use a negative length (ANSI).
  Own bytes of a node = size minus the sizes of its direct children (children lie inside the parent's range;
  checked below).
  Cross-checked with three open-source parsers (all agree): WolvenKit WolvenKit.RED4/Save (CyberpunkSaveReader.cs,
  Compression.cs, NodeWriter.cs @657b905), CyberCAT SaveFile.cs @50db326, niposch/cp2077-save-editor docs/save-container.md
  @cdfaeb6 (verified on 2.5). Chunks are "4ZLX" + raw LZ4 blocks; node offsets are in raw space shifted by data_start
  (= chunk[0].offset); a node's size includes its children. Sizes are all this script needs, so it does not decompress.
  -DumpNode <name> -OutFile <f>: decompresses every chunk ("4ZLX" + u32 raw size + LZ4 block; each chunk must decode to
  exactly its table size) and writes the raw bytes of the first node with that name (subtree included), so the same
  system can be compared byte for byte across saves (autosave fix validation, docs/design-autosave-fix.md).
  Usage: .\save-nodes.ps1 -Save AutoSave-15 [-Top 40] [-OutCsv f.csv] [-DumpNode CommunitySystem -OutFile x.bin]
#>
param([Parameter(Mandatory)][string]$Save, [int]$Top = 40, [string]$OutCsv, [string]$DumpNode, [string]$OutFile)
if (-not ('SaveLz4' -as [type])) {
  Add-Type -TypeDefinition @'
using System;
public static class SaveLz4 {
  // LZ4 block format decoder (lz4.org block format spec): sequences of token, literals, 2-byte offset, match.
  public static int Decode(byte[] src, int s, int sLen, byte[] dst, int d, int dLen) {
    int sEnd = s + sLen, d0 = d, dEnd = d + dLen;
    while (s < sEnd) {
      int token = src[s++];
      int lit = token >> 4;
      if (lit == 15) { int b; do { b = src[s++]; lit += b; } while (b == 255); }
      if (d + lit > dEnd || s + lit > sEnd) throw new Exception("literal overrun");
      Buffer.BlockCopy(src, s, dst, d, lit); s += lit; d += lit;
      if (s >= sEnd) break;                       // last sequence has literals only
      int off = src[s] | (src[s + 1] << 8); s += 2;
      if (off == 0 || d - off < d0) throw new Exception("bad offset");
      int ml = (token & 15) + 4;
      if ((token & 15) == 15) { int b; do { b = src[s++]; ml += b; } while (b == 255); }
      if (d + ml > dEnd) throw new Exception("match overrun");
      int m = d - off;
      for (int i = 0; i < ml; i++) dst[d++] = dst[m++];   // byte-wise: overlapping copies are allowed
    }
    return d - d0;
  }
}
'@
}
$ErrorActionPreference = 'Stop'
$path = if (Test-Path $Save) { $Save } else { Join-Path "$env:USERPROFILE\Saved Games\CD Projekt Red\Cyberpunk 2077" "$Save\sav.dat" }
$b = [IO.File]::ReadAllBytes($path)
function Get-U32([int]$o) { [BitConverter]::ToUInt32($b, $o) }
function Get-Magic([int]$o) { [Text.Encoding]::ASCII.GetString($b, $o, 4) }
if ((Get-Magic 0) -ne 'VASC') { throw 'not a VASC save' }
# chunk table
$fz = -1; for ($i = 4; $i -lt 256; $i++) { if ((Get-Magic $i) -eq 'FZLC') { $fz = $i; break } }
if ($fz -lt 0) { throw 'FZLC chunk table not found' }
$nChunks = Get-U32 ($fz + 4); $raw = 0; $prevEnd = $null; $comp = 0
for ($k = 0; $k -lt $nChunks; $k++) {
  $e = $fz + 8 + 12 * $k; $off = Get-U32 $e; $cs = Get-U32 ($e + 4); $rs = Get-U32 ($e + 8)
  if ($prevEnd -ne $null -and $off -ne $prevEnd) { throw "chunk $k does not start where chunk $($k-1) ends ($off vs $prevEnd)" }
  $prevEnd = $off + $cs; $raw += $rs; $comp += $cs
}
# node table
if ((Get-Magic ($b.Length - 4)) -ne 'ENOD') { throw 'ENOD trailer not found' }
$nt = [int](Get-U32 ($b.Length - 8))
if ((Get-Magic $nt) -ne 'EDON') { throw "EDON not at node-table offset $nt" }
$script:p = $nt + 4
function Read-Vlq { $x = $b[$script:p++]; $neg = ($x -band 0x80) -ne 0; $v = $x -band 0x3F; $sh = 6; $more = ($x -band 0x40) -ne 0
  while ($more) { $x = $b[$script:p++]; $v = $v -bor (($x -band 0x7F) -shl $sh); $sh += 7; $more = ($x -band 0x80) -ne 0 }
  if ($neg) { -$v } else { $v } }
$count = Read-Vlq
$nodes = New-Object 'System.Collections.Generic.List[object]'
for ($k = 0; $k -lt $count; $k++) {
  $len = Read-Vlq; $n = [math]::Abs($len); $name = [Text.Encoding]::ASCII.GetString($b, $script:p, $n); $script:p += $n
  $next = [BitConverter]::ToInt32($b, $script:p); $child = [BitConverter]::ToInt32($b, $script:p + 4); $off = Get-U32 ($script:p + 8); $sz = Get-U32 ($script:p + 12); $script:p += 16
  $nodes.Add([pscustomobject]@{ Id = $k; Name = $name; Next = $next; Child = $child; Offset = [int64]$off; Size = [int64]$sz; Own = [int64]$sz; Parent = -1; Depth = 0 })
}
if ($script:p -ne $b.Length - 8) { throw "node table did not end at the trailer ($($script:p) vs $($b.Length - 8)): layout assumption wrong" }
# tree: children of X = X.Child, then .Next chain
$isChild = New-Object bool[] $count
foreach ($n in $nodes) {
  $c = $n.Child; $sum = 0; $guard = 0
  while ($c -ge 0 -and $guard -lt $count) {
    $ch = $nodes[$c]; $isChild[$c] = $true; $ch.Parent = $n.Id; $sum += $ch.Size
    if ($ch.Offset -lt $n.Offset -or $ch.Offset + $ch.Size -gt $n.Offset + $n.Size) { throw "child $($ch.Name) lies outside parent $($n.Name)" }
    $c = $ch.Next; $guard++
  }
  $n.Own = $n.Size - $sum
}
$roots = @($nodes | Where-Object { -not $isChild[$_.Id] -and $_.Parent -lt 0 })
foreach ($n in $nodes) { $d = 0; $q = $n; while ($q.Parent -ge 0 -and $d -lt 64) { $q = $nodes[$q.Parent]; $d++ }; $n.Depth = $d }
$topNodes = @($nodes | Where-Object Depth -eq 0)
$topSum = ($topNodes | Measure-Object Size -Sum).Sum
"save: $(Split-Path (Split-Path $path -Parent) -Leaf)  file $([math]::Round($b.Length / 1MB, 2)) MB, $nChunks chunks, raw $([math]::Round($raw / 1MB, 2)) MB (compressed $([math]::Round($comp / 1MB, 2)) MB), $count nodes, $($topNodes.Count) top-level"
"top-level nodes cover $([math]::Round($topSum / 1MB, 2)) MB of raw data ($([math]::Round(100 * $topSum / [math]::Max(1, $raw), 1)) %)"
''
'Top-level nodes by size (subtree):'
$topNodes | Sort-Object Size -Descending | Select-Object -First $Top | Format-Table @{ n = 'KB'; e = { [math]::Round($_.Size / 1KB) }; a = 'right' }, @{ n = 'share'; e = { '{0:0.0} %' -f (100 * $_.Size / $topSum) }; a = 'right' }, Name -AutoSize | Out-String -Width 200
'Largest nodes by own bytes (any depth):'
$nodes | Sort-Object Own -Descending | Select-Object -First $Top | Format-Table @{ n = 'own KB'; e = { [math]::Round($_.Own / 1KB) }; a = 'right' }, Depth, Name, @{ n = 'under'; e = { $q = $_; $path2 = @(); while ($q.Parent -ge 0) { $q = $nodes[$q.Parent]; $path2 = , $q.Name + $path2 }; ($path2 -join ' > ') } } -AutoSize | Out-String -Width 250
if ($OutCsv) { $nodes | Select-Object Id, Name, Depth, Parent, Offset, Size, Own | Export-Csv $OutCsv -NoTypeInformation; "written: $OutCsv" }
if ($DumpNode) {
  if (-not $OutFile) { throw '-DumpNode needs -OutFile' }
  $rawBuf = New-Object byte[] $raw; $dpos = 0; $dataStart = Get-U32 ($fz + 8)
  for ($k = 0; $k -lt $nChunks; $k++) {
    $e = $fz + 8 + 12 * $k; $off = [int](Get-U32 $e); $cs = [int](Get-U32 ($e + 4)); $rs = [int](Get-U32 ($e + 8))
    if ((Get-Magic $off) -ne '4ZLX') { throw "chunk $k has no 4ZLX header" }
    if ((Get-U32 ($off + 4)) -ne $rs) { throw "chunk $k header size differs from the table" }
    $n = [SaveLz4]::Decode($b, $off + 8, $cs - 8, $rawBuf, $dpos, $rs)
    if ($n -ne $rs) { throw "chunk $k decoded to $n bytes, table says $rs" }
    $dpos += $rs
  }
  $node = $nodes | Where-Object Name -eq $DumpNode | Select-Object -First 1
  if (-not $node) { throw "node $DumpNode not found" }
  $start = [int]($node.Offset - $dataStart); $len = [int]$node.Size
  $slice = New-Object byte[] $len; [Buffer]::BlockCopy($rawBuf, $start, $slice, 0, $len); [IO.File]::WriteAllBytes($OutFile, $slice)
  "all $nChunks chunks decoded to their table sizes; node $DumpNode ($len bytes at raw offset $start) written: $OutFile"
}
