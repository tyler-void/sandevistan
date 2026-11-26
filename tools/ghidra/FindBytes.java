// FindBytes: Ghidra headless script (sandevistan repo). Searches executable memory blocks for a byte pattern (e.g. the
// little-endian bytes of an immediate constant such as "FZLC" = 46 5A 4C 43) with Ghidra's memory search, and writes
// every hit as an RVA. Works on a -noanalysis import. Map hits to functions with the CDPR address DB boundaries.
// Usage: analyzeHeadless <projDir> <projName> -process <exe> -noanalysis -postScript FindBytes.java "<hex bytes>" <outFile>
import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.Address;
import ghidra.program.model.mem.Memory;
import ghidra.program.model.mem.MemoryBlock;

import java.io.File;
import java.io.PrintWriter;

public class FindBytes extends GhidraScript {
    @Override
    public void run() throws Exception {
        String[] args = getScriptArgs();
        String[] hex = args[0].trim().split("\\s+");
        byte[] pat = new byte[hex.length];
        for (int i = 0; i < hex.length; i++) pat[i] = (byte) Integer.parseInt(hex[i], 16);
        Memory mem = currentProgram.getMemory();
        long base = currentProgram.getImageBase().getOffset();
        int n = 0;
        try (PrintWriter w = new PrintWriter(new File(args[1]))) {
            for (MemoryBlock b : mem.getBlocks()) {
                if (!b.isExecute() || !b.isInitialized()) continue;
                Address a = b.getStart();
                while (a != null && a.compareTo(b.getEnd()) <= 0) {
                    Address hit = mem.findBytes(a, b.getEnd(), pat, null, true, monitor);
                    if (hit == null) break;
                    w.println(String.format("%s|0x%x", b.getName(), hit.getOffset() - base));
                    n++;
                    a = hit.add(1);
                }
            }
        }
        println("hits: " + n);
    }
}
