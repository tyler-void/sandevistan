// SetAnalysisOptions: Ghidra headless pre-script (sandevistan repo). Sets analysis options by their exact names, as
// printed by ListAnalysisOptions.java, before auto-analysis runs. Refuses unknown names (no silent typos).
// Usage: analyzeHeadless ... -import <exe> -scriptPath <repo>\tools\ghidra
//        -preScript SetAnalysisOptions.java "Call Convention ID=false" "Function ID=false" ...
import ghidra.app.script.GhidraScript;

import java.util.Map;

public class SetAnalysisOptions extends GhidraScript {
    @Override
    public void run() throws Exception {
        Map<String, String> current = getCurrentAnalysisOptionsAndValues(currentProgram);
        for (String a : getScriptArgs()) {
            int eq = a.indexOf('=');
            if (eq <= 0) throw new IllegalArgumentException("expected Name=value: " + a);
            String name = a.substring(0, eq).trim(), value = a.substring(eq + 1).trim();
            if (!current.containsKey(name)) throw new IllegalArgumentException("unknown analysis option: " + name);
            setAnalysisOption(currentProgram, name, value);
            println("analysis option " + name + " = " + value + " (was " + current.get(name) + ")");
        }
    }
}
