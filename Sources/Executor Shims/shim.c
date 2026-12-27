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

void *_Nullable swift_executor_hook_exchange_v1(void *_Nullable *_Nullable slot, void *_Nullable value) {
    if (slot == 0) { return 0; }
    return __atomic_exchange_n(slot, value, __ATOMIC_ACQ_REL);
}

// A job is a heap object (two words: metadata and reference count) followed by its two executor-private words.
uintptr_t *_Nonnull swift_executor_job_private_v1(uintptr_t job) {
    return (uintptr_t *)job + 2;
}

// The calling thread, as a number that no other living thread has and that is never 0.
#if defined(_WIN32)

#ifndef WIN32_LEAN_AND_MEAN
#define WIN32_LEAN_AND_MEAN
#endif
#include <windows.h>

uintptr_t swift_executor_thread_current_v1(void) {
    return (uintptr_t)GetCurrentThreadId();
}

#elif defined(__wasi__) && !defined(_REENTRANT)

uintptr_t swift_executor_thread_current_v1(void) {
    return 1;
}

#else

#include <pthread.h>

uintptr_t swift_executor_thread_current_v1(void) {
    return (uintptr_t)pthread_self();
}

#endif
