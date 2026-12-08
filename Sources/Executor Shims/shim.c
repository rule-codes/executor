#include "shim.h"

#if defined(__APPLE__)
#define SWIFT_EXECUTOR_WEAK __attribute__((weak_import))
#elif defined(__ELF__)
#define SWIFT_EXECUTOR_WEAK __attribute__((weak))
#endif

#if defined(SWIFT_EXECUTOR_WEAK)

extern void *_Nullable swift_task_enqueueGlobal_hook SWIFT_EXECUTOR_WEAK;
extern void *_Nullable swift_task_enqueueMainExecutor_hook SWIFT_EXECUTOR_WEAK;

void *_Nullable *_Nullable swift_executor_hook_global_v1(void) {
    return &swift_task_enqueueGlobal_hook;
}

void *_Nullable *_Nullable swift_executor_hook_main_v1(void) {
    return &swift_task_enqueueMainExecutor_hook;
}

#else

void *_Nullable *_Nullable swift_executor_hook_global_v1(void) {
    return 0;
}

void *_Nullable *_Nullable swift_executor_hook_main_v1(void) {
    return 0;
}

#endif

void *_Nullable swift_executor_hook_exchange_v1(void *_Nullable *_Nonnull slot, void *_Nullable value) {
    return __atomic_exchange_n(slot, value, __ATOMIC_ACQ_REL);
}
