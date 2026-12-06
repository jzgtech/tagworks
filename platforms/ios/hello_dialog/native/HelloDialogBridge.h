#pragma once

#include <stdbool.h>
#include "gdextension_interface.h"

#ifdef __cplusplus
extern "C" {
#endif

GDExtensionBool hello_dialog_entry_init(
	GDExtensionInterfaceGetProcAddress p_get_proc_address,
	GDExtensionClassLibraryPtr p_library,
	GDExtensionInitialization *r_initialization
);

void hello_dialog_emit_dismissed(void *instance_user_data, const char *action_name);

#ifdef __cplusplus
}
#endif