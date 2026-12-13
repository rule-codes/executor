#include "shim.h"

#if defined(__APPLE__)
#define SWIFT_EXECUTOR_WEAK __attribute__((weak_import))
#elif defined(__ELF__)
#define SWIFT_EXECUTOR_WEAK __attribute__((weak))
#endif

#if defined(SWIFT_EXECUTOR_WEAK)

extern void *_Nullable swift_task_enqueueGlobal_hook SWIFT_EXECUTOR_WEAK;

void *_Nullable *_Nullable swift_executor_hook_global_v1(void) {
    return &swift_task_enqueueGlobal_hook;
}

#elif defined(_WIN32)

#define WIN32_LEAN_AND_MEAN
#include <windows.h>

void *_Nullable *_Nullable swift_executor_hook_global_v1(void) {
    static const wchar_t *const modules[] = { L"swift_Concurrency.dll", 0 };
    for (int index = 0; index < 2; index++) {
        HMODULE module = GetModuleHandleW(modules[index]);
        if (module == 0) { continue; }
        FARPROC symbol = GetProcAddress(module, "swift_task_enqueueGlobal_hook");
        if (symbol != 0) { return (void *_Nullable *_Nullable)(void *)symbol; }
    }
    return 0;
}

#else

void *_Nullable *_Nullable swift_executor_hook_global_v1(void) {
    return 0;
}

#endif

void *_Nullable swift_executor_hook_exchange_v1(void *_Nullable *_Nonnull slot, void *_Nullable value) {
    return __atomic_exchange_n(slot, value, __ATOMIC_ACQ_REL);
}

// A job is a heap object (two words: metadata and reference count) followed by its two executor-private words.
uintptr_t *_Nonnull swift_executor_job_private_v1(void *_Nonnull job) {
    return (uintptr_t *)job + 2;
}
