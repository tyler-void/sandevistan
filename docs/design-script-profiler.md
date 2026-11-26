# C1: script hot-path profiler, design (2026-11-26)

Goal: find game scripts that do wasted per-frame work, and measure fixes before and after.

## Facts checked tonight
- RED4ext.SDK (a34f0ad) maps three script-execution entry points:
  - `CBaseFunction_ExecuteScripted` (0xE1F920D6): native code calls a scripted function. Signature `bool(CBaseFunction*, CStack*, void*)`, from `Functions-inl.hpp`.
  - `CBaseFunction_ExecuteNative` (0xE1321AEB)
  - `CBaseFunction_InternalExecute` (0x1817231D)
- **CET already hooks `ExecuteScripted` inline.** Its `CScript_RunPureScript` hash 3791200470 equals 0xE1F920D6 (`CyberEngineTweaks/src/reverse/Addresses.h`, hooked with MinHook in `FunctionOverride.cpp`). A second inline hook from our plugin on the same prologue risks breaking CET's Observe/Override, so **it is ruled out**.
- The script VM dispatches bytecode through a function-pointer table, `OpcodeHandlers` (SDK hash 0x39532858, `OpcodeHandlers::Get(op)`). redscript's `crates/io/src/instr.rs` gives `InvokeStatic` = 0x24, `InvokeVirtual` = 0x25 and `ParamEnd` = 0x26. The `ParamEnd` value matches CET's `ParamEndOp = 38`.

## Design
1. **Hook by table swap, not code patch.** At plugin load, after RTTI is ready, save the original handlers for 0x24 and 0x25 and write wrapper pointers into the table. Nothing CET hooks is touched. Restore the table on unload.
2. **What the wrapper does:**
   - Take QPC timestamps before and after calling the original handler. The time is inclusive of the callee.
   - Accumulate per callee: count, inclusive time and max per frame.
   - Use thread-local accumulators, because scripts run on several job threads. They are merged on dump.
3. **Callee identity:**
   - `InvokeStatic`: read the `CBaseFunction*` operand from the instruction stream at `aFrame->code`.
   - `InvokeVirtual`: read the CName operand, i.e. the method name. That is enough for a hot list.
   - **Open question:** the in-memory (cooked) operand layout may differ from redscript's on-disk layout (exit `u16`, line `u16`, function index or pointer, flags `u16`).
   - **Self-validating check:** for the first 1,000 decoded operands, confirm each pointer is a live `CBaseFunction` whose name resolves through `CRTTISystem`. If fewer than 99 % resolve, disable attribution, log it, and fall back to counts by opcode only. Never guess.
4. **Native-to-script entries** (events, OnUpdate, ticks) aren't covered by Invoke opcodes. The proposal is to use CET's existing observation instead, by timing selected `cb func OnUpdate` handlers. Phase 2.
5. **Output:** an `SdvScriptTop(n)` native and an optional CSV, as in sdv_vram. Inert unless `prof.enable` exists. Overhead budget: under 3 % frame time while enabled, measured with the sweep harness (placebo-style A/B: enabled vs disabled).
6. **Acceptance (C2):**
   - It shows the top 30 callees by inclusive ms per frame, standing in the street.
   - Every reported name resolves through RTTI.
   - Overhead is measured.
   - Any per-frame poller found becomes a candidate redscript `@wrapMethod` fix, measured before and after.

## Risks
- Wrong operand decoding: handled by the self-validating check.
- Thread safety of the table swap: do it in `PostRegisterTypes`, before gameplay scripts run.
- The table could be write-protected: use `VirtualProtect` if needed and log it.
