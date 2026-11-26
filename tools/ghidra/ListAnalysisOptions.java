// ListAnalysisOptions: Ghidra headless pre-script (sandevistan repo). Prints every analysis option of the imported
// program with its current value, so a later run can switch off expensive analyzers by their exact names (no guessing).
// Usage: analyzeHeadless <projDir> <projName> -import <exe> -noanalysis -preScript ListAnalysisOptions.java <outFile>
//        -scriptPath <repo>\tools\ghidra   (then delete the throw-away project)
import ghidra.app.script.GhidraScript;

import java.io.File;
import java.io.PrintWriter;
import java.util.Map;
import java.util.TreeMap;

public class ListAnalysisOptions extends GhidraScript {
    @Override
    public void run() throws Exception {
        String[] args = getScriptArgs();
        Map<String, String> opts = new TreeMap<>(getCurrentAnalysisOptionsAndValues(currentProgram));
        try (PrintWriter w = new PrintWriter(new File(args.length > 0 ? args[0] : "analysis-options.txt"))) {
            for (Map.Entry<String, String> e : opts.entrySet()) w.println(e.getKey() + " = " + e.getValue());
        }
        println("analysis options: " + opts.size());
    }
}
