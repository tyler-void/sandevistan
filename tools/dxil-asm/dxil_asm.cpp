// dxil_asm: LLVM IR text (from `dxc -dumpbin`) -> DXIL container, validated and signed, using the official
// DirectXShaderCompiler release's dxcompiler.dll (IDxcAssembler) and dxil.dll (IDxcValidator, in-place sign).
// Part of the shader-replacement route for render finding 6 (fog shader). Usage:
//   dxil_asm <in.ll> <out.dxil> [--compare <original.dxil>]
// Exit 0 = assembled + validated + signed. With --compare it reports whether the DXIL part's bitcode matches.
#include <windows.h>  // full windows.h: dxcapi.h needs IUnknown / IStream / BSTR (not in WIN32_LEAN_AND_MEAN)
#include <cstdio>
#include <fstream>
#include <sstream>
#include <string>
#include <vector>
#include "dxcapi.h"

static std::string ReadAll(const char* p)
{
    std::ifstream f(p, std::ios::binary);
    std::stringstream s;
    s << f.rdbuf();
    return s.str();
}

// returns the bytes of a named part ("DXIL") of a DXBC container, or empty
static std::string Part(const std::string& c, const char* fourcc)
{
    if (c.size() < 32 || c.compare(0, 4, "DXBC") != 0)
        return {};
    const uint32_t count = *reinterpret_cast<const uint32_t*>(c.data() + 28);
    for (uint32_t i = 0; i < count; ++i)
    {
        const uint32_t off = *reinterpret_cast<const uint32_t*>(c.data() + 32 + 4 * i);
        if (off + 8 > c.size())
            return {};
        if (c.compare(off, 4, fourcc) == 0)
        {
            const uint32_t size = *reinterpret_cast<const uint32_t*>(c.data() + off + 4);
            return c.substr(off + 8, size);
        }
    }
    return {};
}

static std::vector<std::string> PartNames(const std::string& c)
{
    std::vector<std::string> r;
    if (c.size() < 32 || c.compare(0, 4, "DXBC") != 0)
        return r;
    const uint32_t count = *reinterpret_cast<const uint32_t*>(c.data() + 28);
    for (uint32_t i = 0; i < count; ++i)
    {
        const uint32_t off = *reinterpret_cast<const uint32_t*>(c.data() + 32 + 4 * i);
        r.emplace_back(c.substr(off, 4));
    }
    return r;
}

int main(int argc, char** argv)
{
    if (argc < 3)
    {
        std::fprintf(stderr, "usage: dxil_asm <in.ll> <out.dxil> [--compare <original.dxil>]\n");
        return 2;
    }
    HMODULE comp = LoadLibraryW(L"dxcompiler.dll");
    HMODULE val = LoadLibraryW(L"dxil.dll");
    if (!comp || !val)
    {
        std::fprintf(stderr, "dxcompiler.dll / dxil.dll not found next to the exe\n");
        return 3;
    }
    auto createComp = reinterpret_cast<DxcCreateInstanceProc>(GetProcAddress(comp, "DxcCreateInstance"));
    auto createVal = reinterpret_cast<DxcCreateInstanceProc>(GetProcAddress(val, "DxcCreateInstance"));
    IDxcUtils* utils = nullptr;
    IDxcAssembler* asmb = nullptr;
    IDxcValidator* v = nullptr;
    if (FAILED(createComp(CLSID_DxcUtils, __uuidof(IDxcUtils), reinterpret_cast<void**>(&utils))) ||
        FAILED(createComp(CLSID_DxcAssembler, __uuidof(IDxcAssembler), reinterpret_cast<void**>(&asmb))) ||
        FAILED(createVal(CLSID_DxcValidator, __uuidof(IDxcValidator), reinterpret_cast<void**>(&v))))
    {
        std::fprintf(stderr, "cannot create DXC objects\n");
        return 3;
    }
    const std::string ll = ReadAll(argv[1]);
    IDxcBlobEncoding* src = nullptr;
    utils->CreateBlob(ll.data(), static_cast<UINT32>(ll.size()), DXC_CP_UTF8, &src);
    IDxcOperationResult* res = nullptr;
    HRESULT st = E_FAIL;
    if (FAILED(asmb->AssembleToContainer(src, &res)) || FAILED(res->GetStatus(&st)) || FAILED(st))
    {
        IDxcBlobEncoding* err = nullptr;
        if (res && SUCCEEDED(res->GetErrorBuffer(&err)) && err)
            std::fprintf(stderr, "assemble failed:\n%.*s\n", static_cast<int>(err->GetBufferSize()), static_cast<const char*>(err->GetBufferPointer()));
        return 4;
    }
    IDxcBlob* container = nullptr;
    res->GetResult(&container);
    IDxcOperationResult* vr = nullptr;
    v->Validate(container, DxcValidatorFlags_InPlaceEdit, &vr);  // validates and writes the signature hash in place
    HRESULT vst = E_FAIL;
    vr->GetStatus(&vst);
    if (FAILED(vst))
    {
        IDxcBlobEncoding* err = nullptr;
        if (SUCCEEDED(vr->GetErrorBuffer(&err)) && err)
            std::fprintf(stderr, "validation failed:\n%.*s\n", static_cast<int>(err->GetBufferSize()), static_cast<const char*>(err->GetBufferPointer()));
        return 5;
    }
    const std::string out(static_cast<const char*>(container->GetBufferPointer()), container->GetBufferSize());
    std::ofstream(argv[2], std::ios::binary).write(out.data(), out.size());
    std::printf("assembled + validated + signed: %zu bytes, parts:", out.size());
    for (auto& n : PartNames(out))
        std::printf(" %s", n.c_str());
    std::printf("\n");
    if (argc >= 5 && std::string(argv[3]) == "--compare")
    {
        const std::string orig = ReadAll(argv[4]);
        std::printf("original: %zu bytes, parts:", orig.size());
        for (auto& n : PartNames(orig))
            std::printf(" %s", n.c_str());
        std::printf("\n");
        const std::string a = Part(out, "DXIL"), b = Part(orig, "DXIL");
        std::printf("DXIL part: ours %zu bytes, original %zu bytes, identical: %s\n", a.size(), b.size(), (a == b) ? "YES" : "no");
        const std::string pa = Part(out, "PSV0"), pb = Part(orig, "PSV0");
        std::printf("PSV0 part identical: %s\n", (!pa.empty() && pa == pb) ? "YES" : "no");
    }
    return 0;
}
