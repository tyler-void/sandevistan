# How recent AI systems get high GPU utilization and memory efficiency, and what carries over to Cyberpunk 2077 on an RTX 3060 Laptop (6 GB, ~80 W)

Scope: primary sources were fetched on 2026-11-26. These include arXiv papers and abstracts, DeepSeek GitHub repos, NVIDIA developer blogs and the vLLM blog. One spec table is from Wikipedia and is labelled secondary.

Each section separates three things:
- what the sources say (cited);
- my reasoning (Inferences);
- what I could not verify (Gaps).

Target hardware, used throughout the inferences: the GA106 RTX 3060 Laptop has 30 SMs, a 3 MB L2, 6 GB GDDR6 on a 192-bit bus and a nominal 336 GB/s. That is about 10.94 FP32 TFLOPS at the top boost clock. It is Ampere, with third-generation Tensor Cores (FP16, BF16, TF32, sparsity) — [Wikipedia, GeForce RTX 30 series (secondary)](https://en.wikipedia.org/wiki/GeForce_RTX_30_series).

---

## 1. DeepSeek-V3 / R1 and the open-source week releases

### Takeaway
DeepSeek's gains come from co-designing around the narrowest resource. They:
- cut bytes moved and stored (FP8 GEMMs and dispatch, an MLA latent KV cache);
- hid the slow interconnect behind compute (DualPipe, dedicated communication SMs with warp specialization);
- kept the parallel workers evenly loaded without hurting quality (bias-based MoE balancing).

The reported utilization is modest: MFU of about 39–44% at 2048 GPUs. The headline win is cost per useful result, not peak utilization.

### Cited Findings

**Cost, cluster and H800 constraints**
- DeepSeek-V3 took 2,788K H800 GPU-hours in total: pre-training 2,664K, context extension 119K, post-training 5K. At an assumed $2 per GPU-hour that is $5.576M. The figure excludes prior research and ablations. Pre-training cost 180K GPU-hours per trillion tokens on a 2,048-GPU cluster — [DeepSeek-V3 Technical Report, arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
- Nodes have 8 GPUs on NVLink/NVSwitch, joined by InfiniBand. The report gives NVLink 160 GB/s against IB 50 GB/s (about 3.2x). Of the H800's 132 SMs, 20 are reserved for communication — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
- **Source conflict.** The ISCA 2025 paper says H800 NVLink was cut "from 900 GB/s to 400 GB/s" (Sec 4.1). In Sec 4.3 it gives 200 GB/s, with about 160 GB/s achievable. The V3 report uses 160 GB/s. Treat 160 GB/s as the achieved figure and the others as nominal or inconsistent — [Insights into DeepSeek-V3, arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)

**FP8 mixed precision (bottleneck: compute throughput and memory bandwidth/capacity)**
- What runs in FP8:
  - All three Linear GEMMs (Fprop, Dgrad, Wgrad), in E4M3.
  - Cached activations and MoE dispatch.
- What stays at higher precision:
  - Embedding, output head, MoE gating, normalization and attention.
  - MoE combine (BF16).
  - Master weights, weight gradients and optimizer states. AdamW moments are BF16. — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
- Quantization is fine-grained. Activations are scaled per 1x128 tile and weights per 128x128 block, with scales computed online. Partial sums are promoted to FP32 on CUDA cores every N_C = 128 elements (about 4 WGMMAs). Relative loss error against BF16 stayed below 0.25% — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
- Hopper's limited accumulation precision is a real hazard:
  - With K = 4096, limited Tensor Core accumulation gave a maximum relative error of "nearly 2%" — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
  - The V3 report says Hopper keeps only the top 14 bits of each mantissa product. It says at least 34 bits are needed for a precise FP32 result from 32 FP8×FP8 products — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
  - The ISCA paper says 13 fraction bits, accumulating into "FP22" (1 sign, 8 exponent, 13 mantissa bits). This is a minor 13-versus-14-bit inconsistency between the two DeepSeek documents — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)
- Fine-grained FP8 dispatch cuts communication volume by 50% against BF16. LogFMT-8bit beat E4M3 and E5M2 on accuracy, but it was not deployed: fusing its encode/decode into all-to-all added 50–100% overhead — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)

**DualPipe (bottleneck: communication latency and bandwidth)**
- DualPipe overlaps compute with communication across paired forward and backward chunks. Each chunk is split into attention, all-to-all dispatch, MLP, all-to-all combine and PP communication.
- Pipeline bubbles:
  - 1F1B: (PP−1)(F+B).
  - DualPipe: (PP/2−1)(F&B+B−3W).
  - The cost is 2x parameter copies and PP+1 activation memory.
- Cross-node expert parallelism alone gives a compute-to-communication ratio of about 1:1, which is why overlap was mandatory.
- Communication kernels use 20 SMs in 10 channels. Separate warps handle IB send, IB-to-NVLink forwarding and NVLink receive (warp specialization) — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
- DualPipe, EPLB (an expert-parallel load balancer) and the profiling data were open-sourced on Day 4 — [deepseek-ai/open-infra-index](https://github.com/deepseek-ai/open-infra-index)

**MLA (bottleneck: KV-cache memory capacity and decode bandwidth)**
- Only the compressed KV latent c_t^KV (d_c = 512) and a decoupled RoPE key (dimension 64) are cached. The model has 128 heads of dimension 128 — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
- KV cache per token in BF16:
  - DeepSeek-V3 (MLA): 70.272 KB.
  - Qwen-2.5 72B (GQA): 327.680 KB, or 4.66x.
  - LLaMA-3.1 405B (GQA): 516.096 KB, or 7.28x. — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)
- The ISCA paper frames this as a "memory wall": LLM memory demand grows more than 1000% per year, while HBM capacity grows less than 50% per year — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)

**Auxiliary-loss-free MoE load balancing (bottleneck: load imbalance, meaning idle workers)**
- A per-expert bias b_i is added to the affinity score, but only to choose the top-K experts. The gate value still uses the unbiased score.
- After each step, b_i moves by γ according to load. γ = 0.001 for the first 14.3T tokens, then 0.
- A small sequence-wise loss is kept, with α = 0.0001.
- Each layer has 256 routed experts plus 1 shared, with 8 routed experts active per token. Each token is capped at 4 nodes — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)

**Compute per token and measured utilization**
- Compute per token at sequence length 4096:
  - DeepSeek-V3 MoE (671B): 250 GFLOPS per token.
  - Qwen-72B dense: 394 GFLOPS.
  - LLaMA-405B dense: 2,448 GFLOPS. — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)
- Training MFU on 2,048 GPUs: 43.73% non-causal and 38.94% causal. That is 432 and 385 TFLOPS, or about 272.8B tokens per day. The multi-plane and multi-rail fat-tree networks are within 0.05 percentage points of each other — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)
- The V3 report itself gives no MFU number. It says "near-full computation-communication overlap" qualitatively — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)

**Inference limits (a latency floor set by the interconnect)**
- Theoretical time per output token (TPOT) is 14.76 ms over 400 Gbps IB, about 67 tokens per second. Real performance is lower.
- Over GB200 NVL72 the theoretical TPOT is about 0.82 ms, or about 1,200 tokens per second. This was not validated.
- Each expert-parallel all-to-all takes 120.96 µs over IB against 6.72 µs over NVL72.
- Multi-token prediction gets 80–90% acceptance for the second token and about 1.8x generation speed — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)
- Local deployment: PCs with AI SoCs reach "nearly 20 TPS". Dense 70B-class models reach "only single-digit TPS". KTransformers runs full V3 on a server with a consumer GPU (about $10K) at nearly 20 TPS — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)

**Open-source week (Feb 2025) numbers, as reported by DeepSeek**

| Day | Release | Reported numbers and claims |
|---|---|---|
| 1 | FlashMLA (original Hopper release) | 3,000 GB/s when memory-bound and 580 TFLOPS BF16 when compute-bound on H800. Paged KV cache with block size 64 |
| 2 | DeepEP | MoE expert-parallel communication over NVLink and RDMA, with native FP8 dispatch. No numbers in the index |
| 3 | DeepGEMM | Up to 1,350+ FP8 TFLOPS on Hopper, about 300 lines of core logic, fully JIT-compiled |
| 5 | 3FS | 6.6 TiB/s aggregate read on 180 nodes, 3.66 TiB/min GraySort on 25 nodes, and 40+ GiB/s per client node for KV-cache lookup |
| 6 | Inference system | 73.7k input and 14.8k output tokens per second per H800 node, and a claimed 545% cost-profit margin |

All rows: [deepseek-ai/open-infra-index](https://github.com/deepseek-ai/open-infra-index)
- The current FlashMLA repo has moved on. It now targets Blackwell (SM100/SM103) and Ascend 950, with FP8 and FP4 KV caches and sparse attention. Hopper support was removed in the 2026.09.30 release — [deepseek-ai/FlashMLA](https://github.com/deepseek-ai/FlashMLA)

**DeepSeek's hardware wish-list (ISCA paper)**
- Higher or configurable accumulation precision.
- Native group-scaled (fine-grained) quantization in Tensor Cores.
- Communication co-processors to free SMs for compute.
- Unified scale-up and scale-out networking.
- Hardware synchronization primitives.
- DRAM-stacked accelerators — [arXiv 2505.09343](https://arxiv.org/html/2505.09343v1); also [arXiv 2412.19437 §3.5](https://arxiv.org/html/2412.19437v1)
- The V3 report adds that fusing the FP8 cast with TMA access could cut off-chip memory traffic by "roughly 50%" — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)

### Inferences

These are the principles stated plainly.

1. **Don't move or store what you can reconstruct cheaply.** MLA caches a 512-dimensional latent and re-expands it on use. This trades compute for capacity and bandwidth.
2. **Lower precision only where the error is bounded.** Keep sensitive paths (normalization, gating, accumulation) wide. Use fine-grained scales so outliers in one region don't wreck another.
3. **If a resource is slow, hide it.** Overlap it with independent work, and give the slow path its own dedicated workers (20 SMs for communication).
4. **Balance load without distorting the objective.** The bias affects only the routing decision, not the output.
5. **Measure the real limiter before optimizing.** DeepSeek's whole design is shaped by the H800's weak NVLink and by HBM capacity.

How these map to Cyberpunk on the 3060 Laptop:
- (1) and (2) map onto game rendering as:
  - block-compressed textures (BC1/BC7 are fixed-rate, about 4–8 bits per pixel);
  - smaller G-buffer and render-target formats (R11G11B10F instead of RGBA16F; see Section 6);
  - upscaling such as DLSS, which renders fewer pixels and reconstructs the rest.
- (3) maps onto async compute and copy queues overlapping graphics. In a shipped D3D12 game such as Cyberpunk that is fixed by the engine, and an external modder cannot restructure queue submission.
- Not transferable: DualPipe, DeepEP, 3FS, multi-plane fat-tree networking, EPLB and MoE routing. They solve multi-GPU or multi-node problems, and a single laptop GPU has none. Treat any claim of "DeepSeek-style optimization" for a single-GPU game as hype.
- Hopper-only features in DeepSeek's kernels: WGMMA, TMA, the FP8 tensor cores and thread-block clusters. DeepGEMM and the original FlashMLA cannot run on GA106 — see Section 3.

### Gaps
- DeepEP's own bandwidth and latency figures (intranode NVLink GB/s, internode RDMA GB/s, low-latency µs) are not in the index page. I did not fetch the DeepEP README, so they are not reported here.
- The DeepSeek-R1 report (RL training) was not fetched. It is mostly training-recipe material with little systems efficiency content relevant here. This is an assumption, not verified.
- I did not read the Day 6 inference-system document in full: prefill/decode disaggregation, its EP sizes and its overlap of dual micro-batches. Only the headline numbers from the index are reported.

---

## 2. Qwen2.5 / Qwen3 / Qwen3-Next efficiency techniques

### Takeaway
Qwen saves memory and compute through architecture:
- grouped-query attention, to shrink the KV cache;
- fine-grained sparse MoE, so few parameters are active per token;
- in Qwen3-Next, a hybrid of linear attention (Gated DeltaNet) and standard attention in a 3:1 ratio, which bounds memory growth with context.

The throughput claims are Qwen's own and depend on the implementation.

### Cited Findings
- **Qwen3 dense models** use GQA with 8 KV heads at every size. Query heads run from 16 (0.6B) to 64 (32B). The other changes:
  - QK-Norm is added "to ensure stable training".
  - The QKV-bias from Qwen2 is removed.
  - SwiGLU, RoPE and pre-norm RMSNorm are used.
  - Context is 32K on the small models and 128K from 4B up — [Qwen3 Technical Report, arXiv 2505.09388](https://arxiv.org/html/2505.09388v1)
- **Qwen3 MoE**:
  - Qwen3-30B-A3B has 48 layers and 32 Q / 4 KV heads.
  - Qwen3-235B-A22B has 94 layers and 64 Q / 4 KV heads.
  - Both have 128 experts with 8 active and no shared experts, unlike Qwen2.5-MoE.
  - Both use a global-batch load-balancing loss — [arXiv 2505.09388](https://arxiv.org/html/2505.09388v1)
- **Long context**: the RoPE base frequency rises from 10,000 to 1,000,000 (ABF). YaRN plus Dual Chunk Attention gives "a four-fold increase in sequence length capacity during inference" — [arXiv 2505.09388](https://arxiv.org/html/2505.09388v1)
- **Qwen3-Next-80B-A3B**:
  - 80B total parameters, 3B active.
  - 48 layers laid out as 12 × (3 × Gated DeltaNet→MoE, then 1 × Gated Attention→MoE).
  - Gated Attention has 16 Q heads, 2 KV heads and head dimension 256.
  - The MoE has 512 experts, 10 active plus 1 shared, with expert intermediate dimension 512.
  - Native context is 262,144 tokens — [Qwen3-Next-80B-A3B-Instruct model card](https://huggingface.co/Qwen/Qwen3-Next-80B-A3B-Instruct)
- **Qwen3-Next claims, vendor-reported and against Qwen3-32B-Base**:
  - "10% of the total training cost".
  - "10 times inference throughput for context over 32K tokens".
  - Multi-token prediction for speculative decoding.
  - The card itself warns that efficiency "depend[s] highly on the implementation" — [model card](https://huggingface.co/Qwen/Qwen3-Next-80B-A3B-Instruct)
- **Independent check (secondary)**: DeepLearning.AI reports that at 4K input tokens, Qwen3-Next generated about 3x faster than Qwen3-32B. That is far less than 10x, and consistent with the gain growing with context length — [The Batch / DeepLearning.AI (secondary)](https://www.deeplearning.ai/the-batch/alibabas-new-model-uses-hybrid-attention-layers-and-a-sparse-moe-architecture-for-speed-and-performance)

### Inferences
- The principle is to make per-item state cost sub-linear, or constant, in the size of the world.
  - GQA shares K/V across query heads.
  - Linear attention keeps a fixed-size recurrent state instead of a growing KV cache.
  - A few full-attention layers are kept for quality.
- The game analogy is level-of-detail and the clipmap or virtual-texture idea. You keep a bounded working set (fixed-size page pools, a capped streaming budget) instead of state that grows with scene size. Cyberpunk already has this: a streaming system and LOD.
- An external modder can only:
  - tune its budgets and distances through engine ini or menu options;
  - change asset sizes and formats with mods.
- MoE "activate only what's needed" is a loose analogue of culling and LOD selection. The mechanism is not transferable. Game rendering has no learned router and needs no load-balancing loss.
- Treat the "10x throughput" figure as vendor marketing for a specific long-context regime. It says nothing about GPU utilization on graphics workloads.

### Gaps
- The Qwen2.5 technical report was not fetched. Its GQA and MoE details come only indirectly, via DeepSeek's KV-per-token comparison (327.68 KB per token for Qwen-2.5 72B).
- I did not retrieve the official Qwen3-Next blog post. The qwen.ai page returned no content. Its per-context prefill and decode speedup numbers are therefore not recorded.
- I found no Qwen-published memory or throughput benchmarks for consumer GPUs.

---

## 3. FlashAttention 1, 2, 3: IO-awareness, tiling, asynchrony, FP8

### Takeaway
FlashAttention's central insight is to count bytes, not FLOPs.
- Attention was slow because it wrote and re-read the N×N score matrix to off-chip HBM.
- Tiling the computation so the intermediates stay in on-chip SRAM, and recomputing rather than storing, turns a memory-bound operator into a compute-bound one.
- FA2 then raised occupancy and cut non-matmul work.
- FA3 overlapped data movement and the two instruction types using Hopper-only asynchronous hardware.

### Cited Findings
- **FlashAttention-1**:
  - It is "IO-aware", accounting for "reads and writes between levels of GPU memory".
  - It uses tiling to cut traffic between HBM and on-chip SRAM, and the authors claim it is IO-optimal across a range of SRAM sizes.
  - Attention memory falls from quadratic to linear, with no approximation.
  - Measured gains: about 15% end-to-end on BERT-large (sequence 512) against the MLPerf 1.1 record, about 3x on GPT-2 (1K) and about 2.4x on Long-Range Arena — [FlashAttention, arXiv 2205.14135](https://arxiv.org/abs/2205.14135)
- **FlashAttention-2**:
  - About 2x faster than FA1.
  - Reaches 50–73% of theoretical peak FLOPs/s on A100, against 25–40% for FA1.
  - Up to 225 TFLOPs/s per A100 in GPT training, which is 72% MFU.
  - The techniques: fewer non-matmul FLOPs; parallelizing a single head across thread blocks to raise occupancy; splitting work between warps to cut shared-memory communication — [FlashAttention-2, arXiv 2307.08691](https://arxiv.org/abs/2307.08691)
- **FlashAttention-3**:
  - 1.5–2.0x faster on H100.
  - Up to 740 TFLOPs/s in FP16, which is 75% utilization. FP8 reaches close to 1.2 PFLOPs/s.
  - FP8 numerical error is 2.6x lower than a baseline FP8 attention.
  - The authors note FA2 reaches "only 35% utilization on the H100".
  - The techniques:
    1. Warp specialization, using the asynchrony of Tensor Cores and TMA to overlap compute with data movement.
    2. Interleaving block-wise matmul and softmax.
    3. Block quantization and "incoherent processing" for FP8. — [FlashAttention-3, arXiv 2407.08608](https://arxiv.org/abs/2407.08608)
- **Hopper-only hardware that FA3 relies on**:
  - TMA is "a new Tensor Memory Accelerator (TMA) unit" in H100. One thread builds a copy descriptor and the hardware generates the addresses, which "frees the threads to execute other independent work".
  - FP8 Tensor Cores (E4M3, E5M2) are new in H100.
  - Thread-block clusters and distributed shared memory are new in H100 (about 7x faster block-to-block exchange than going through global memory).
  - The asynchronous barrier gains transaction (byte) counting in H100 — [NVIDIA Hopper Architecture In-Depth](https://developer.nvidia.com/blog/nvidia-hopper-architecture-in-depth/)
- **What Ampere already had**:
  - Asynchronous global-to-shared copies through the `LoadGlobalStoreShared` (LDGSTS) instruction.
  - Shared-memory asynchronous barriers.
  - With A100 async copy, every thread still generated addresses and looped over the copy region. TMA removes that — [NVIDIA Hopper Architecture In-Depth](https://developer.nvidia.com/blog/nvidia-hopper-architecture-in-depth/)

### Inferences
- **Principles**:
  1. Put producer and consumer in the same kernel so intermediates never leave the chip (fusion).
  2. Tile to the size of the fast memory.
  3. Recompute rather than spill when compute is cheap and bandwidth is not.
  4. Keep the slow unit busy by overlapping loads with math (software pipelining or double buffering).
  5. Fix occupancy: enough parallel work per SM to hide latency.
- These map closely onto real-time rendering:
  - Merging fullscreen post passes, so that bloom, tonemap, color grading and chromatic aberration don't each round-trip the frame through VRAM.
  - Tile-based or clustered lighting that keeps light lists on chip.
  - Compute-shader groupshared tiling in blurs, SSAO and SSR.
  - Smaller intermediate formats.
  - NVIDIA's own game-profiling guidance matches: for a pass with VRAM SOL% above 60%, it suggests "merging the pass with another one" — see Section 6.
- **The external-modding limit**: Cyberpunk's passes and shaders are compiled into the shipped game.
  - A mod cannot fuse REDengine passes without shader replacement or a native D3D12 hook. That is a large, fragile undertaking and likely to break with patches.
  - What an external modder can do is turn off or simplify passes (engine ini and menu options), lower render resolution through DLSS, and shrink assets.
  - The principle helps decide which options matter most: anything that removes a full-resolution read and write of a render target at 3440x1440. This is a hypothesis to measure, not a measured result.
- **Hardware on GA106**:
  - GA106 is Ampere, so it has none of TMA, WGMMA, FP8 Tensor Cores, thread-block clusters or DSMEM. These are confirmed new in Hopper by NVIDIA's Hopper blog.
  - FA3's Hopper-specific techniques do not apply. FA2-style ideas (tiling, occupancy, LDGSTS async copy) are Ampere-era and do apply in principle.
  - **Assumption**: that consumer GA10x (compute capability 8.6) has the same LDGSTS async copy as GA100. That comes from my knowledge of the CUDA docs and was not fetched here.
  - Ada (RTX 40) has FP8 Tensor Cores; Ampere does not. I did not fetch a primary source for the Ada claim.

### Gaps
- I did not fetch Tri Dao's blog posts or the FA papers' full roofline and IO-complexity derivations. The exact HBM-access bound, Θ(N²d²/M), is stated from memory and not cited.
- FA2's own measured numbers on consumer Ampere (RTX 30) GPUs were not found.

---

## 4. PagedAttention / vLLM: paging the KV cache

### Takeaway
vLLM applied OS virtual memory to the KV cache. It uses fixed-size blocks, a per-request block table (page table), allocation on demand and reference-counted copy-on-write sharing. Earlier systems wasted 60–80% of KV memory to fragmentation and over-reservation; vLLM wastes under 4%. That freed memory allows larger batches, which is where the 2–4x throughput comes from.

### Cited Findings
- KV memory is large and grows and shrinks dynamically. Fragmentation and duplication limit batch size. PagedAttention is "inspired by classical virtual memory and paging techniques in operating systems".
- vLLM reaches "near-zero waste" and 2–4x throughput at the same latency against FasterTransformer and Orca. Gains grow with longer sequences, bigger models and more complex decoding — [vLLM, SOSP 2023, arXiv 2309.06180](https://arxiv.org/abs/2309.06180)
- Detailed figures from the authors' launch post:
  - Existing systems "waste 60% – 80% of memory". vLLM wastes under 4%, and only in a sequence's last block.
  - Throughput is up to 24x that of HF Transformers and up to 3.5x that of HF TGI.
  - Copy-on-write sharing cuts memory for parallel sampling and beam search by up to 55%, for up to 2.2x throughput.
  - LLaMA-13B KV cache reaches up to 1.7 GB per sequence.
  - The authors say serving is limited by memory — [vLLM blog, 2023-06-20](https://vllm.ai/blog/2023-06-20-vllm)
- The same paging idea runs through DeepSeek's stack. FlashMLA used a paged KV cache with block size 64. 3FS serves KV-cache lookups at 40+ GiB/s per client — [open-infra-index](https://github.com/deepseek-ai/open-infra-index)
- **The game-side analogue already exists in D3D12**:
  - Tiled (reserved) resources plus Sampler Feedback.
  - Microsoft's demo cut committed texture memory from 524,288 KB to 51,584 KB, about a tenth, for a full-mip-chain tiled texture. That is a demo, not a game measurement.
  - Sampler feedback tells the streamer which mips were actually sampled, so it stops guessing and over-loading — [Microsoft DirectX blog: Sampler Feedback](https://devblogs.microsoft.com/directx/coming-to-directx-12-sampler-feedback-some-useful-once-hidden-data-unlocked/)
  - Tom's Hardware (secondary) reported only about a 5% performance gain in 3DMark's sampler feedback test and framed it mainly as a memory optimization — [Tom's Hardware](https://www.tomshardware.com/news/3d-mark-sampler-feedback)

### Inferences
- **Principles**:
  1. Allocate in fixed-size pages so free memory is never stranded in unusable fragments.
  2. Map logical to physical memory through an indirection table so data can be scattered.
  3. Commit memory only for what is actually touched.
  4. Share identical data by reference and copy only on write.
- On a 6 GB card the binding constraint is often capacity. When the working set overflows VRAM, the driver or the game evicts and re-uploads over PCIe, which shows up as stutter rather than a lower average fps.
- These ideas transfer conceptually to texture and mesh streaming. Cyberpunk's streamer is internal to REDengine.
- An external modder cannot add sampler feedback or tiled residency to the game. They can:
  - adjust the streaming budget and pool settings, if the engine exposes them (check `data/gameoptions-2.5.txt` per project rules);
  - avoid texture mods that bloat the resident set;
  - watch VRAM use with the GPU logger to detect overcommit.
- **Caution**: "LLM paging" is not a direct analogue for frame-rate gains. In vLLM, freed memory turns into throughput through larger batches. A game has no batch dimension to exploit. The benefit is avoiding eviction thrash and stutter, not raising utilization.

### Gaps
- Whether Cyberpunk 2077 uses D3D12 tiled resources or sampler feedback internally was not established. It needs engine-side investigation, such as RTTI or an API trace with PIX or Nsight, which is outside this research scope.

---

## 5. Quantization for inference on consumer GPUs (INT4/FP8 weight-only, AWQ, GPTQ)

### Takeaway
Weight-only 3–4-bit quantization speeds up single-stream LLM decoding mainly because decoding is bandwidth-bound: each token must stream every weight from VRAM. Quarter-size weights mean roughly a quarter of the bytes per token. Compute is not the limiter, so the dequantization math is nearly free.

### Cited Findings
- **GPTQ**:
  - One-shot quantization to 3–4 bits per weight, with reasonable results even at 2-bit or ternary.
  - Quantizes 175B-parameter models in about 4 GPU-hours and enables single-GPU inference of 175B models.
  - End-to-end speedup over FP16 is about 3.25x on A100 and about 4.5x on A6000 — [GPTQ, arXiv 2210.17323](https://arxiv.org/abs/2210.17323)
- **AWQ**:
  - Protecting only 1% of salient weights "can greatly reduce quantization error".
  - Salient channels are identified from activation statistics, not weight magnitude. They are protected by an equivalent per-channel scaling, with no backpropagation.
  - The TinyChat runtime is more than 3x faster than HF FP16 on desktop and mobile GPUs, and enables a 70B Llama-2 on mobile GPUs — [AWQ, arXiv 2306.00978](https://arxiv.org/abs/2306.00978)
- **DeepSeek's FP8 pattern** is fine-grained scales (1x128, 128x128) with wide accumulation, keeping sensitive operators at high precision — [arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)
- **Ampere's Tensor Cores** support FP16, BF16, TF32 and sparsity. FP8 is not listed for this generation; NVIDIA presents FP8 Tensor Cores as new in H100 — [Wikipedia RTX 30 (secondary)](https://en.wikipedia.org/wiki/GeForce_RTX_30_series); [NVIDIA Hopper In-Depth](https://developer.nvidia.com/blog/nvidia-hopper-architecture-in-depth/)

### Inferences
- **Principle**: in a bandwidth-bound workload, every byte removed is time saved, and spare ALU time pays for decompression. Use per-group or per-block scales so a few outliers don't force coarse quantization everywhere. Protect the small set of sensitive values.
- **Rendering analogues**, strongest first:
  1. **Block-compressed textures (BC1–BC7) are already "weight-only quantization with per-block scales".** Each 4x4 block stores endpoints and indices, and the texture unit decodes them for free on sample. Shipped Cyberpunk textures are already BC-compressed, as is standard for D3D12 games (not verified per-asset). A modder's lever is ensuring texture mods also use BC formats and sensible resolutions.
  2. **Render-target precision.** Changing RGBA16F to R11G11B10F gave a 19% gain on one bandwidth- or latency-limited pass in NVIDIA's example (Section 6). Modders cannot change Cyberpunk's internal render-target formats without native hooks.
  3. **DLSS and other upscaling** is the largest practical "precision reduction" available: fewer shaded pixels with learned reconstruction. Its quality costs are visible to this user (shimmer, ghosting), so state them.
- **Not transferable**: AWQ and GPTQ calibration algorithms, FP8 GEMMs on GA106 (no FP8 Tensor Cores), and INT4 weight packing. Game shaders aren't matrix multiplies over stored weights. DLSS's own network precision is NVIDIA's, and the user cannot change it.

### Gaps
- No primary source fetched gives quantized-LLM decode benchmarks on an RTX 3060 Laptop specifically.
- I did not fetch a primary source on BC format bit rates (Microsoft texture block compression docs). "4–8 bits per pixel" is from general knowledge and should be checked before the report states it.

---

## 6. Roofline basics and how game rendering passes look on it

### Takeaway
The roofline model bounds attainable throughput at min(peak compute, bandwidth × arithmetic intensity). Arithmetic intensity is FLOPs per byte of DRAM traffic. Below the ridge point a kernel is memory-bound; above it, compute-bound.

Game rendering is usually analysed with NVIDIA's per-unit "Speed-of-Light %" method rather than a single roofline. A graphics pass has many fixed-function limiters, and its classic bottlenecks are latency and occupancy, not only DRAM.

### Cited Findings
- **The roofline model** (Williams, Waterman and Patterson, "Roofline: An Insightful Visual Performance Model for Multicore Architectures", CACM 52(4), 2009, [doi:10.1145/1498765.1498785](https://doi.org/10.1145/1498765.1498785)):
  - Attainable FLOP/s = min(peak FLOP/s, peak memory bandwidth × operational intensity).
  - The ridge point is the intensity at which a kernel becomes compute-bound.
  - "Ceilings" below the roof represent missing optimizations.
  - **Caveat**: the Berkeley PDF returned HTTP 401 in this session. This is stated from my knowledge of the paper, with the DOI given; confirm it against the paper before quoting.
- **NVIDIA's Peak-Performance-Percentage (SOL%) method for any GPU workload, games included**:
  - Each unit (SM, L1/TEX, L2, VRAM, CROP/ZROP, PD, VAF and so on) gets an SOL%: achieved throughput as a share of its maximum over elapsed cycles.
  - Top SOL% above 80% means the pass is efficient: remove work from that unit or move it to another.
  - Top SOL% below 60% means units are idle, stalling or on slow paths. Look at occupancy, cache hit rates, slow formats or CPU limits.
  - VRAM SOL% above 60% suggests "merging the pass with another one".
  - A low SM Active% on geometry work hints at async-compute opportunity.
  - Frequent graphics/compute switches and barriers drain the pipeline — [NVIDIA: The Peak-Performance-Percentage Analysis Method](https://developer.nvidia.com/blog/the-peak-performance-analysis-method-for-optimizing-any-gpu-workload/)
- **Measured rendering-pass examples** (GTX 1060 and 1080 era) — [same NVIDIA article](https://developer.nvidia.com/blog/the-peak-performance-analysis-method-for-optimizing-any-gpu-workload/)

| Pass | Measured SOL% | Limiter and fix |
|---|---|---|
| HBAO+ blur | SM 94.5%, TEX 94.5% | SM-to-TEX interface; use fewer texture instructions |
| HBAO+ coarse AO | SM 93.4%, TEX 71.9% | Math-limited; shade fewer pixels or do less math |
| Motion blur final | Top SOL 40.7% | Latency-limited. Removing an early-exit branch raised occupancy. RGBA16F→R11G11B10F gave +19%, and loop unrolling a further +24%, from 5.05 to 3.44 ms (47% combined) |
| SSR | SM 49.1%, L2 36.8%, TEX 35.8% | Poor 54.6% TEX hit rate; texture latency hard to hide |
| Tiled lighting compute | SM 70.4%, L2 67.5% | Mixed SM and L2 limits |
| Shadow map | PD 31.6% | Primitive-distributor bound; 32→16-bit indices helped substantially |

- **Target hardware numbers** (secondary source): 336 GB/s (288 GB/s Max-Q) from 14 GT/s on 192-bit, 10.94 FP32 TFLOPS at the 1,703 MHz top boost, a 3 MB L2 and 60–115 W TGP — [Wikipedia (secondary)](https://en.wikipedia.org/wiki/GeForce_RTX_30_series)

### Inferences
- **Ridge point.** By my arithmetic, 10.94 TFLOPS / 336 GB/s ≈ 33 FP32 FLOP per DRAM byte at full boost. At about 80 W the sustained core clock will sit below the 1,703 MHz top boost, so the real ridge is lower. The project's GPU logs suggest about 6,820 MHz memory, which by my inference means ≈ 13.6 Gbps and about 327 GB/s. That rests on the assumption that nvidia-smi's GDDR6 clock is half the data rate; verify it.
  - A fullscreen post pass reading and writing a few RGBA16F targets at 3440x1440 (about 5 Mpx) moves tens of MB per pass. Ten such passes is hundreds of MB per frame, which costs about 1 ms or more per 330 MB at this bandwidth. That is illustrative arithmetic, not a measurement.
  - So bandwidth-heavy post-processing at ultrawide resolution is a plausible limiter, and DLSS input resolution scales it directly.
- **The 3 MB L2 is small.** Render targets at 3440x1440 do not fit, so pass-to-pass reuse through L2 is limited. This strengthens the case for fewer, fused or lower-resolution passes, which the game controls and not the mod.
- **Mapping AI principles to roofline classes in rendering**:
  - Memory-bound passes (post-processing, blurs, G-buffer resolve, SSR) benefit from fusion, smaller formats and lower resolution. These are the FlashAttention and quantization lessons.
  - Compute-bound passes (heavy lighting, path tracing, the DLSS network on Tensor Cores) benefit from doing less work: fewer rays, fewer pixels.
  - Latency- or occupancy-bound passes (the motion blur and SSR examples) gain from code-level changes that the modder cannot make in a shipped game.
- **Measurement path on this machine.** The SOL% method needs Nsight Graphics GPU Trace, which is free from NVIDIA. It would give per-pass classification of Cyberpunk frames and turn these hypotheses into measurements. It is a profiler, not a debugger. Check whether NVIDIA's frame-capture tools conflict with Vanguard before using them while Valorant is installed. I have not verified that.

### Gaps
- I found no primary source that analyses Cyberpunk 2077's (REDengine 4) render passes on a roofline or with SOL%. Per-pass costs for this game must be measured, for example with Nsight Graphics GPU Trace or PIX timing captures.
- The NVIDIA examples are from Pascal-era GPUs. Absolute percentages will differ on Ampere, but the method carries over.
- The sustained clocks of an RTX 3060 Laptop at about 80 W were not sourced. Use the project's own GPU logs.

---

## 7. Transferability assessment for Cyberpunk 2077 on a 6 GB, ~80 W RTX 3060 Laptop, externally modded (synthesis)

### Takeaway
Five underlying principles transfer to real-time rendering:
1. Count bytes, not FLOPs.
2. Keep intermediates on chip (fusion and tiling).
3. Lower precision with fine-grained scaling where the error is bounded.
4. Commit memory only for what is touched (paging and residency).
5. Overlap slow units with independent work.

But REDengine already applies most of them internally. An external modder can reach them only through exposed knobs: resolution and DLSS, pass toggles and quality levels, streaming budgets and asset formats. The multi-node and training techniques do not transfer at all.

### Cited Findings
- The unifying evidence that byte-count reduction pays:
  - MLA's 4.7–7.3x smaller KV cache ([arXiv 2505.09343](https://arxiv.org/html/2505.09343v1));
  - FA1's tiling to avoid HBM round-trips ([arXiv 2205.14135](https://arxiv.org/abs/2205.14135));
  - vLLM cutting 60–80% waste to under 4% ([vLLM blog](https://vllm.ai/blog/2023-06-20-vllm));
  - weight-only 3–4-bit quantization at 3–4.5x decode speed ([GPTQ](https://arxiv.org/abs/2210.17323), [AWQ](https://arxiv.org/abs/2306.00978)).
- The unifying evidence that overlap and occupancy pay:
  - FA2 at 50–73% utilization against 25–40% for FA1 ([arXiv 2307.08691](https://arxiv.org/abs/2307.08691));
  - FA3 at 75% utilization against FA2's 35% on H100, using async hardware ([arXiv 2407.08608](https://arxiv.org/abs/2407.08608));
  - DualPipe hiding a 1:1 compute-to-communication ratio ([arXiv 2412.19437](https://arxiv.org/html/2412.19437v1)).
- Even DeepSeek's heavily engineered training reached only 39–44% MFU ([arXiv 2505.09343](https://arxiv.org/html/2505.09343v1)). The goal "near-100% utilization" is not what these systems achieved.
- The rendering-side equivalents are documented by NVIDIA (pass merging, smaller formats, async compute) and Microsoft (sampler feedback residency): [NVIDIA SOL% method](https://developer.nvidia.com/blog/the-peak-performance-analysis-method-for-optimizing-any-gpu-workload/), [Microsoft Sampler Feedback](https://devblogs.microsoft.com/directx/coming-to-directx-12-sampler-feedback-some-useful-once-hidden-data-unlocked/)

### Inferences

**Transfers, and onto what** — ranked by how much an external modder can actually do in Cyberpunk:

1. **Fewer bytes per frame through resolution and precision.** This is the principle of quantization and MLA. The practical lever is DLSS render resolution and pass-quality options that lower internal render-target resolution (SSR, volumetrics, AO quality). It is the highest-leverage knob on a bandwidth-limited 192-bit, 3 MB-L2 GPU at 3440x1440. It trades image quality, which this user notices, so each change must be stated with its quality cost.
2. **Residency and paging discipline (vLLM, sampler feedback).** The lever is streaming-pool and budget settings and texture-mod hygiene: BC formats, no 8K textures on a 6 GB card. The target is to keep the working set under about 6 GB so the game doesn't thrash over PCIe. The expected benefit is fewer frame-time spikes, not more average fps. Measure 1% lows and frame-time variance, not just the average.
3. **Pass removal or merging (FlashAttention fusion).** A modder cannot fuse REDengine passes. They can disable low-value fullscreen passes (film grain, chromatic aberration, lens flare, motion blur and similar) that each cost a full-resolution read and write. This is cheap, verifiable and quality-neutral or positive for many players. The project's option atlas is the place to measure costs.
4. **Overlap (async compute and copy queues, DualPipe-like).** This is engine-internal. Whatever async-compute use REDengine does or doesn't do is out of external reach, except for any engine ini toggles that actually exist in the 2.5 dump. Check `data/gameoptions-2.5.txt`; do not guess key names.
5. **Measure the limiter before optimizing (DeepSeek's whole approach, and NVIDIA SOL%).** Profile Cyberpunk frames per pass with Nsight GPU Trace to classify each pass as VRAM-, TEX-, SM- or latency-bound before choosing knobs. This is the most "engine-understanding" transfer, and it fits the project's stated aim.

**Hype or not transferable:**
- DualPipe, DeepEP, EPLB, MoE routing and auxiliary-loss-free balancing, the multi-plane fat-tree network, 3FS and Smallpond, and the inference-cluster economics. These are multi-GPU, multi-node or training-specific.
- FP8 training tricks, DeepGEMM, FlashMLA and FA3 kernels. They need Hopper or Blackwell hardware (WGMMA, TMA, FP8 Tensor Cores, clusters and DSMEM), none of which GA106 has. They are also CUDA compute kernels, not D3D12 graphics passes.
- AWQ and GPTQ algorithms. They target stored matrix weights; games already have the analogous texture block compression.
- "10x throughput" headlines (Qwen3-Next) and "545% margin" figures (DeepSeek Day 6). They are vendor-reported, regime-specific and irrelevant to frame times.
- Any mod marketed as "applying DeepSeek or FlashAttention to Cyberpunk" without shader-level access to the engine should be treated as hype. The ideas are already standard practice in modern renderers. What is new in the AI work is the rigor of IO accounting, not the ideas.

**Hopper-only features absent on GA106 (Ampere, SM 8.6):**
- TMA.
- WGMMA (warpgroup MMA).
- FP8 Tensor Cores (E4M3/E5M2).
- Thread-block clusters with distributed shared memory.
- Transaction-count asynchronous barriers.

Ampere has LDGSTS async global-to-shared copy and basic async barriers, and Tensor Cores for FP16, BF16, TF32 and INT8/INT4 with 2:4 sparsity. Two caveats on the Ampere list:
- INT8/INT4 support on GA10x was not confirmed by a fetched source. The Wikipedia snippet lists FP16, BF16, TF32 and sparsity only.
- Tensor Cores and async copy are reachable only through compute APIs or DLSS. Game shaders in D3D12 do not use them unless the engine does.

### Gaps
- No source establishes which Cyberpunk 2077 passes are bandwidth-bound on this GPU. That needs a per-pass GPU trace on this machine, gated by the presence and Vanguard rules.
- I could not verify whether Nsight Graphics or PIX capture is safe alongside Vanguard.
- The real bandwidth and clock figures at the user's ~80 W stock mode should be taken from the project's GPU logger, not from spec sheets.
