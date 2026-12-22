#ifndef XPAD_ENTITLEMENTS_H
#define XPAD_ENTITLEMENTS_H

#include <stdbool.h>
#include <stdint.h>

#ifdef __cplusplus
extern "C" {
#endif

bool xpad_has_get_task_allow(void);
bool xpad_has_increased_memory_limit(void);
bool xpad_has_extended_virtual_addressing(void);
uint64_t xpad_available_memory_mb(void);
bool xpad_is_traced(void);
bool xpad_is_cs_debugged(void);
bool xpad_try_increase_memlimit(void);

#ifdef __cplusplus
}
#endif

#endif
