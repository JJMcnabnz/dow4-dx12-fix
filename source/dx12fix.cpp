// DOW4 DX12 fix: drop-in version.dll proxy for Dawn of War IV (Unity 6000.3.23f1).
// The game ships every compute shader for D3D11 only (renderer id 2). Under -force-d3d12
// Unity finds no D3D12 (id 18) variant and every kernel is "not found", so the screen is black.
// This relabels D3D11 compute variants as D3D12 while they load. D3D12 accepts the same DXBC.
// Does nothing unless the game is launched with -force-d3d12.
#include <windows.h>
#include <cstdarg>
#include <cstdio>
#include <cstring>
#include <cwchar>

// ---- version.dll forwarding (every export jumps to the real system32 copy) ----
#define VERSION_EXPORTS(X) X(GetFileVersionInfoA) X(GetFileVersionInfoByHandle) X(GetFileVersionInfoExA) \
    X(GetFileVersionInfoExW) X(GetFileVersionInfoSizeA) X(GetFileVersionInfoSizeExA) X(GetFileVersionInfoSizeExW) \
    X(GetFileVersionInfoSizeW) X(GetFileVersionInfoW) X(VerFindFileA) X(VerFindFileW) X(VerInstallFileA) \
    X(VerInstallFileW) X(VerLanguageNameA) X(VerLanguageNameW) X(VerQueryValueA) X(VerQueryValueW)

#define DECL_PTR(n) extern "C" void* p_##n; void* p_##n = nullptr;
VERSION_EXPORTS(DECL_PTR)
#define STUB(n) ".globl " #n "\n" #n ": jmp *p_" #n "(%rip)\n"
asm(".text\n" VERSION_EXPORTS(STUB));

// ---- hook target table: Unity 6000.3.23f1 UnityPlayer_Win64_player_il2cpp_x64, PDB 9940FAB57B914D5AB5AE6173D18F6812-1 ----
// shortcut: fixed RVAs checked against exact bytes, upgrade to a pattern scan if the game moves to another Unity build.
struct Target { const char* name; DWORD rva; unsigned char bytes[15]; void* tramp; };
static Target g_targets[] = {
    {"ComputeShaderPlatformVariant::Transfer<StreamedBinaryRead>", 0x5e3460,
     {0x48,0x89,0x5c,0x24,0x10, 0x48,0x89,0x6c,0x24,0x18, 0x48,0x89,0x74,0x24,0x20}, nullptr},
    {"ComputeShaderPlatformVariant::Transfer<SafeBinaryRead>", 0x5e2ff0,
     {0x48,0x8b,0xc4, 0x48,0x89,0x50,0x10, 0x48,0x89,0x48,0x08, 0x55, 0x53, 0x41,0x56}, nullptr},
};

enum { kRendererD3D11 = 2, kRendererD3D12 = 18 };  // GfxDeviceRenderer ids
static volatile LONG g_relabelled = 0;
static wchar_t g_logPath[MAX_PATH];

static void Log(const char* fmt, ...) {
    if (!g_logPath[0]) return;
    FILE* f = _wfopen(g_logPath, L"a");
    if (!f) return;
    va_list ap; va_start(ap, fmt); vfprintf(f, fmt, ap); va_end(ap);
    fputc('\n', f); fclose(f);
}

typedef void (*TransferFn)(void* self, void* transfer);

// targetRenderer is the first field of ComputeShaderPlatformVariant (offset 0, confirmed in disassembly).
static void Relabel(void* self) {
    int* renderer = (int*)self;
    if (*renderer == kRendererD3D11) {
        *renderer = kRendererD3D12;
        if (InterlockedIncrement(&g_relabelled) == 1) Log("first compute variant relabelled D3D11 -> D3D12: fix is active");
    }
}
static void HookStreamed(void* self, void* t) { ((TransferFn)g_targets[0].tramp)(self, t); Relabel(self); }
static void HookSafe(void* self, void* t)     { ((TransferFn)g_targets[1].tramp)(self, t); Relabel(self); }
static void* const g_hooks[] = {(void*)HookStreamed, (void*)HookSafe};

static void WriteAbsJmp(unsigned char* at, void* dest) {  // jmp [rip+0]; dq dest  (14 bytes)
    at[0] = 0xFF; at[1] = 0x25; memset(at + 2, 0, 4); memcpy(at + 6, &dest, 8);
}

static bool InstallHook(unsigned char* base, Target& t, void* hook) {
    unsigned char* fn = base + t.rva;
    if (memcmp(fn, t.bytes, sizeof t.bytes) != 0) { Log("SKIP %s: bytes differ (different Unity build?)", t.name); return false; }
    // trampoline = the 15 stolen bytes (all position independent) + jump back
    unsigned char* tr = (unsigned char*)VirtualAlloc(nullptr, 64, MEM_COMMIT | MEM_RESERVE, PAGE_EXECUTE_READWRITE);
    if (!tr) { Log("FAIL %s: VirtualAlloc", t.name); return false; }
    memcpy(tr, fn, 15);
    WriteAbsJmp(tr + 15, fn + 15);
    t.tramp = tr;
    DWORD old;
    if (!VirtualProtect(fn, 15, PAGE_EXECUTE_READWRITE, &old)) { Log("FAIL %s: VirtualProtect", t.name); return false; }
    WriteAbsJmp(fn, hook);
    fn[14] = 0x90;
    VirtualProtect(fn, 15, old, &old);
    FlushInstructionCache(GetCurrentProcess(), fn, 15);
    Log("OK   %s hooked at UnityPlayer+0x%lx", t.name, t.rva);
    return true;
}

static bool WantsD3D12() {
    wchar_t* cmd = GetCommandLineW();
    for (wchar_t* p = cmd; *p; ++p)
        if (_wcsnicmp(p, L"-force-d3d12", 12) == 0) return true;
    return false;
}

BOOL WINAPI DllMain(HINSTANCE self, DWORD reason, LPVOID) {
    if (reason == DLL_PROCESS_ATTACH) {
        DisableThreadLibraryCalls(self);
        GetModuleFileNameW(self, g_logPath, MAX_PATH);
        wchar_t* slash = wcsrchr(g_logPath, L'\\');
        wcscpy(slash ? slash + 1 : g_logPath, L"dow4-dx12fix.log");

        wchar_t sys[MAX_PATH];
        GetSystemDirectoryW(sys, MAX_PATH);
        wcscat(sys, L"\\version.dll");
        HMODULE real = LoadLibraryW(sys);
        if (!real) { Log("FATAL: cannot load system version.dll"); return FALSE; }
#define RESOLVE(n) p_##n = (void*)GetProcAddress(real, #n);
        VERSION_EXPORTS(RESOLVE)

        // UnityCrashHandler64.exe also imports version.dll: stay silent in any process without UnityPlayer.
        unsigned char* up = (unsigned char*)GetModuleHandleW(L"UnityPlayer.dll");
        if (!up) { g_logPath[0] = 0; return TRUE; }
        if (FILE* f = _wfopen(g_logPath, L"w")) fclose(f);
        Log("DOW4 DX12 fix loaded (pid %lu)", GetCurrentProcessId());
        if (!WantsD3D12()) { Log("-force-d3d12 not on command line: doing nothing"); return TRUE; }
        for (int i = 0; i < 2; ++i) InstallHook(up, g_targets[i], g_hooks[i]);
    } else if (reason == DLL_PROCESS_DETACH) {
        Log("relabelled %ld compute variants D3D11 -> D3D12", g_relabelled);
    }
    return TRUE;
}
