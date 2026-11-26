// DecompileTargets: Ghidra headless script (sandevistan repo). Decompiles a list of functions given by RVA and writes
// one text file per function plus an index of callers/callees, so sampled hot spots (sdv_stall) can be read.
// Works on an import WITHOUT auto-analysis (-noanalysis): each target is disassembled by flow from its entry, made a
// function, and its direct call targets are disassembled/created too (depth set by the 3rd argument, default 1), so
// the decompiler output names callees as FUN_<address> instead of raw pointers.
//
// Usage:
//   analyzeHeadless <projDir> <projName> -import <exe> -noanalysis
//       -scriptPath <repo>\tools\ghidra -postScript DecompileTargets.java <targets.txt> <outDir> [calleeDepth]
// targets.txt: one "<name> 0x<rva>" per line (data\ghidra-targets-*.txt).
// Output goes to <outDir> OUTSIDE the repo: decompiled game code is never committed (project rule).
import ghidra.app.decompiler.DecompInterface;
import ghidra.app.decompiler.DecompileResults;
import ghidra.app.script.GhidraScript;
import ghidra.program.model.address.Address;
import ghidra.program.model.listing.Function;
import ghidra.program.model.listing.Instruction;
import ghidra.program.model.listing.InstructionIterator;
import ghidra.program.model.symbol.FlowType;
import ghidra.program.model.symbol.Reference;

import java.io.File;
import java.io.PrintWriter;
import java.nio.file.Files;
import java.util.ArrayList;
import java.util.LinkedHashSet;
import java.util.List;
import java.util.Set;

public class DecompileTargets extends GhidraScript {
    private long base;

    private Function ensureFunction(Address a) throws Exception {
        Function f = getFunctionAt(a);
        if (f != null) return f;
        f = getFunctionContaining(a);
        if (f != null) return f;
        if (getInstructionAt(a) == null) disassemble(a);
        f = createFunction(a, null);
        return f != null ? f : getFunctionAt(a);
    }

    private List<Address> callTargets(Function f) {
        List<Address> out = new ArrayList<>();
        InstructionIterator it = currentProgram.getListing().getInstructions(f.getBody(), true);
        while (it.hasNext()) {
            Instruction ins = it.next();
            FlowType ft = ins.getFlowType();
            if (!ft.isCall()) continue;
            for (Reference r : ins.getReferencesFrom()) {
                if (r.getReferenceType().isCall()) out.add(r.getToAddress());
            }
        }
        return out;
    }

    @Override
    public void run() throws Exception {
        String[] args = getScriptArgs();
        if (args.length < 2) { println("usage: DecompileTargets <targets.txt> <outDir> [calleeDepth]"); return; }
        int depth = args.length > 2 ? Integer.parseInt(args[2]) : 1;
        List<String> lines = Files.readAllLines(new File(args[0]).toPath());
        File out = new File(args[1]);
        out.mkdirs();
        base = currentProgram.getImageBase().getOffset();
        DecompInterface dec = new DecompInterface();
        dec.openProgram(currentProgram);
        try (PrintWriter index = new PrintWriter(new File(out, "index.txt"))) {
            index.println("name|rva|func_entry_rva|func_size|depth|callees(rva)");
            for (String line : lines) {
                line = line.trim();
                if (line.isEmpty() || line.startsWith("#")) continue;
                String[] p = line.split("\\s+");
                if (p.length < 2 || p[1].equals("NOTFOUND")) continue;
                long rva = Long.decode(p[1]);
                Address a = currentProgram.getAddressFactory().getDefaultAddressSpace().getAddress(base + rva);
                // the target, then its call targets level by level
                List<Address> level = new ArrayList<>();
                level.add(a);
                Set<Address> done = new LinkedHashSet<>();
                for (int d = 0; d <= depth && !level.isEmpty(); d++) {
                    List<Address> next = new ArrayList<>();
                    for (Address x : level) {
                        if (!done.add(x)) continue;
                        Function f = ensureFunction(x);
                        if (f == null) { index.println(p[0] + "|" + String.format("0x%x", x.getOffset() - base) + "|none|0|" + d + "|"); continue; }
                        StringBuilder callees = new StringBuilder();
                        List<Address> ct = callTargets(f);
                        for (Address c : ct) { callees.append(String.format("%x ", c.getOffset() - base)); if (d < depth) next.add(c); }
                        long entry = f.getEntryPoint().getOffset() - base;
                        String name = d == 0 ? p[0] : String.format("%s__callee_%x", p[0], entry);
                        index.println(String.format("%s|0x%x|%x|%d|%d|%s", name, x.getOffset() - base, entry, f.getBody().getNumAddresses(), d, callees.toString().trim()));
                        DecompileResults r = dec.decompileFunction(f, 120, monitor);
                        try (PrintWriter w = new PrintWriter(new File(out, name + ".c"))) {
                            w.println(String.format("// %s  entry rva %x  size %d bytes  depth %d", name, entry, f.getBody().getNumAddresses(), d));
                            w.println("// callees: " + callees.toString().trim());
                            w.println(r != null && r.decompileCompleted() ? r.getDecompiledFunction().getC() : "// decompile failed: " + (r == null ? "null" : r.getErrorMessage()));
                        }
                    }
                    level = next;
                }
                println("decompiled " + p[0] + " (+callees)");
            }
        }
        dec.dispose();
    }
}
