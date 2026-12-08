#ifndef SWIFT_EXECUTOR_SHIM_H
#define SWIFT_EXECUTOR_SHIM_H

#ifdef __cplusplus
extern "C" {
#endif

void *_Nullable *_Nullable swift_executor_hook_global_v1(void);

void *_Nullable *_Nullable swift_executor_hook_main_v1(void);

void *_Nullable swift_executor_hook_exchange_v1(void *_Nullable *_Nonnull slot, void *_Nullable value);

#ifdef __cplusplus
}
#endif

#endif
