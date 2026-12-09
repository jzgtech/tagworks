#import <Foundation/Foundation.h>
#import <UIKit/UIKit.h>
#include <stdint.h>
#include <stdlib.h>
#include <string.h>
#include "HelloDialogBridge.h"

static GDExtensionClassLibraryPtr g_library = NULL;
static GDExtensionInterfaceGetProcAddress g_get_proc = NULL;

typedef void (*EmitSignalFunc)(
	GDExtensionObjectPtr p_instance,
	GDExtensionConstStringNamePtr p_signal_name,
	const GDExtensionConstVariantPtr *p_args,
	GDExtensionInt p_argument_count
);

static GDExtensionInterfaceClassdbRegisterExtensionClass2 f_classdb_register_class2 = NULL;
static GDExtensionInterfaceClassdbRegisterExtensionClassMethod f_classdb_register_method = NULL;
static GDExtensionInterfaceClassdbRegisterExtensionClassSignal f_classdb_register_signal = NULL;
static GDExtensionInterfaceObjectSetInstance f_object_set_instance = NULL;
static EmitSignalFunc f_object_emit_signal = NULL;
static GDExtensionInterfaceStringNewWithUtf8Chars f_string_new_utf8 = NULL;
static GDExtensionInterfaceStringNameNewWithUtf8Chars f_string_name_new_utf8 = NULL;
static GDExtensionInterfaceVariantDestroy f_variant_destroy = NULL;
static GDExtensionInterfaceGetVariantToTypeConstructor f_get_variant_to_type = NULL;
static GDExtensionInterfaceVariantGetPtrDestructor f_variant_get_ptr_destructor = NULL;
static GDExtensionInterfaceStringToUtf8Chars f_str_to_utf8 = NULL;
static GDExtensionInterfaceClassdbConstructObject f_construct_obj = NULL;

static GDExtensionPtrDestructor f_string_destructor = NULL;
static GDExtensionPtrDestructor f_string_name_destructor = NULL;

typedef struct {
	GDExtensionObjectPtr godot_object;
} DialogInstanceData;

typedef struct {
	uint8_t bytes[16];
} StringNameStorage;

typedef struct {
	uint8_t bytes[16];
} StringStorage;

typedef struct {
	uint8_t bytes[32];
} VariantStorage;

static void init_string_name(StringNameStorage *storage, const char *utf8) {
	memset(storage->bytes, 0, sizeof(storage->bytes));
	f_string_name_new_utf8((GDExtensionStringNamePtr)storage->bytes, utf8);
}

static void destroy_string_name(StringNameStorage *storage) {
	if (f_string_name_destructor) {
		f_string_name_destructor((GDExtensionTypePtr)storage->bytes);
	}
}

static void init_string_utf8(StringStorage *storage, const char *utf8) {
	memset(storage->bytes, 0, sizeof(storage->bytes));
	f_string_new_utf8((GDExtensionStringPtr)storage->bytes, utf8);
}

static void destroy_string(StringStorage *storage) {
	if (f_string_destructor) {
		f_string_destructor((GDExtensionTypePtr)storage->bytes);
	}
}

static UIViewController *find_top_view_controller(void) {
	UIViewController *top = nil;
	for (UIScene *scene in [UIApplication sharedApplication].connectedScenes) {
		if (![scene isKindOfClass:[UIWindowScene class]]) {
			continue;
		}
		UIWindowScene *windowScene = (UIWindowScene *)scene;
		for (UIWindow *window in windowScene.windows) {
			if (window.isKeyWindow) {
				top = window.rootViewController;
				break;
			}
		}
		if (!top && windowScene.windows.count > 0) {
			top = windowScene.windows.firstObject.rootViewController;
		}
		if (top) {
			break;
		}
	}
	while (top.presentedViewController) {
		top = top.presentedViewController;
	}
	return top;
}

static void present_hello_dialog_objc(
	NSString *title,
	NSString *message,
	void *bridgePtr,
	void (^onDismiss)(void *bridgePtr, NSString *action)
) {
	dispatch_async(dispatch_get_main_queue(), ^{
		UIViewController *presenter = find_top_view_controller();
		if (!presenter) {
			if (onDismiss) {
				onDismiss(bridgePtr, @"no_presenter");
			}
			return;
		}

		UIAlertController *alert = [UIAlertController alertControllerWithTitle:title
		                                                               message:message
		                                                        preferredStyle:UIAlertControllerStyleAlert];

		[alert addAction:[UIAlertAction actionWithTitle:@"Say Hi"
		                                          style:UIAlertActionStyleDefault
		                                        handler:^(__unused UIAlertAction *action) {
			if (onDismiss) {
				onDismiss(bridgePtr, @"say_hi");
			}
		}]];

		[alert addAction:[UIAlertAction actionWithTitle:@"Close"
		                                          style:UIAlertActionStyleCancel
		                                        handler:^(__unused UIAlertAction *action) {
			if (onDismiss) {
				onDismiss(bridgePtr, @"close");
			}
		}]];

		[presenter presentViewController:alert animated:YES completion:nil];
	});
}

void hello_dialog_emit_dismissed(void *instance_user_data, const char *action_name) {
	DialogInstanceData *data = (DialogInstanceData *)instance_user_data;
	if (!data || !data->godot_object) {
		return;
	}

	StringNameStorage signal_name;
	init_string_name(&signal_name, "dialog_dismissed");

	StringStorage action_str;
	init_string_utf8(&action_str, action_name ? action_name : "");

	VariantStorage action_var;
	memset(action_var.bytes, 0, sizeof(action_var.bytes));
	GDExtensionVariantFromTypeConstructorFunc str_to_var =
		f_get_variant_to_type(GDEXTENSION_VARIANT_TYPE_STRING);
	str_to_var((GDExtensionVariantPtr)action_var.bytes, (GDExtensionTypePtr)action_str.bytes);

	const GDExtensionConstVariantPtr args[1] = { (GDExtensionConstVariantPtr)action_var.bytes };
	f_object_emit_signal(
		data->godot_object,
		(GDExtensionConstStringNamePtr)signal_name.bytes,
		args,
		1
	);

	f_variant_destroy((GDExtensionVariantPtr)action_var.bytes);
	destroy_string(&action_str);
	destroy_string_name(&signal_name);
}

static void show_hello_dialog_call(
	void *method_userdata,
	GDExtensionClassInstancePtr p_instance,
	const GDExtensionConstVariantPtr *p_args,
	GDExtensionInt p_argument_count,
	GDExtensionVariantPtr r_return,
	GDExtensionCallError *r_error
) {
	(void)method_userdata;
	(void)r_return;

	if (p_argument_count < 2) {
		if (r_error) {
			r_error->error = GDEXTENSION_CALL_ERROR_TOO_FEW_ARGUMENTS;
			r_error->expected = 2;
		}
		return;
	}

	StringStorage title_str;
	StringStorage message_str;
	memset(title_str.bytes, 0, sizeof(title_str.bytes));
	memset(message_str.bytes, 0, sizeof(message_str.bytes));

	GDExtensionTypeFromVariantConstructorFunc var_to_str =
		f_get_variant_to_type(GDEXTENSION_VARIANT_TYPE_STRING);
	var_to_str((GDExtensionTypePtr)title_str.bytes, (GDExtensionVariantPtr)p_args[0]);
	var_to_str((GDExtensionTypePtr)message_str.bytes, (GDExtensionVariantPtr)p_args[1]);

	GDExtensionInt title_len = f_str_to_utf8((GDExtensionConstStringPtr)title_str.bytes, NULL, 0);
	char *title_buf = malloc((size_t)title_len + 1);
	f_str_to_utf8((GDExtensionConstStringPtr)title_str.bytes, title_buf, title_len);
	title_buf[title_len] = '\0';

	GDExtensionInt msg_len = f_str_to_utf8((GDExtensionConstStringPtr)message_str.bytes, NULL, 0);
	char *msg_buf = malloc((size_t)msg_len + 1);
	f_str_to_utf8((GDExtensionConstStringPtr)message_str.bytes, msg_buf, msg_len);
	msg_buf[msg_len] = '\0';

	NSString *nsTitle = [NSString stringWithUTF8String:title_buf] ?: @"";
	NSString *nsMessage = [NSString stringWithUTF8String:msg_buf] ?: @"";
	free(title_buf);
	free(msg_buf);
	destroy_string(&title_str);
	destroy_string(&message_str);

	present_hello_dialog_objc(nsTitle, nsMessage, p_instance, ^(void *bridgePtr, NSString *action) {
		const char *cAction = [action UTF8String] ?: "dismissed";
		hello_dialog_emit_dismissed(bridgePtr, cAction);
	});
}

static GDExtensionObjectPtr native_hello_dialog_create(void *p_class_userdata) {
	(void)p_class_userdata;

	StringNameStorage parent_name;
	init_string_name(&parent_name, "RefCounted");
	GDExtensionObjectPtr obj = f_construct_obj((GDExtensionConstStringNamePtr)parent_name.bytes);
	destroy_string_name(&parent_name);

	DialogInstanceData *data = calloc(1, sizeof(DialogInstanceData));
	data->godot_object = obj;

	StringNameStorage class_name;
	init_string_name(&class_name, "NativeHelloDialog");
	f_object_set_instance(obj, (GDExtensionConstStringNamePtr)class_name.bytes, data);
	destroy_string_name(&class_name);

	return obj;
}

static void native_hello_dialog_free(void *p_class_userdata, GDExtensionClassInstancePtr p_instance) {
	(void)p_class_userdata;
	if (p_instance) {
		free(p_instance);
	}
}

static void initialize_scene_level(void *userdata, GDExtensionInitializationLevel p_level) {
	(void)userdata;
	if (p_level != GDEXTENSION_INITIALIZATION_SCENE) {
		return;
	}

	NSLog(@"[NativeHelloDialog] initialize_scene_level called");

	StringNameStorage class_name;
	StringNameStorage parent_name;
	init_string_name(&class_name, "NativeHelloDialog");
	init_string_name(&parent_name, "RefCounted");

	GDExtensionClassCreationInfo2 info;
	memset(&info, 0, sizeof(info));
	info.create_instance_func = native_hello_dialog_create;
	info.free_instance_func = native_hello_dialog_free;

	f_classdb_register_class2(
		g_library,
		(GDExtensionConstStringNamePtr)class_name.bytes,
		(GDExtensionConstStringNamePtr)parent_name.bytes,
		&info
	);

	StringNameStorage method_name;
	StringNameStorage arg0_name;
	StringNameStorage arg1_name;
	StringNameStorage str_type_name;
	init_string_name(&method_name, "show_hello_dialog");
	init_string_name(&arg0_name, "title");
	init_string_name(&arg1_name, "message");
	init_string_name(&str_type_name, "String");

	GDExtensionPropertyInfo args_info[2];
	memset(args_info, 0, sizeof(args_info));

	args_info[0].type = GDEXTENSION_VARIANT_TYPE_STRING;
	args_info[0].name = (GDExtensionStringNamePtr)arg0_name.bytes;
	args_info[0].class_name = (GDExtensionStringNamePtr)str_type_name.bytes;

	args_info[1].type = GDEXTENSION_VARIANT_TYPE_STRING;
	args_info[1].name = (GDExtensionStringNamePtr)arg1_name.bytes;
	args_info[1].class_name = (GDExtensionStringNamePtr)str_type_name.bytes;

	GDExtensionClassMethodInfo method_info;
	memset(&method_info, 0, sizeof(method_info));
	method_info.name = (GDExtensionStringNamePtr)method_name.bytes;
	method_info.call_func = show_hello_dialog_call;
	method_info.method_flags = GDEXTENSION_METHOD_FLAGS_DEFAULT;
	method_info.argument_count = 2;
	method_info.arguments_info = args_info;

	f_classdb_register_method(
		g_library,
		(GDExtensionConstStringNamePtr)class_name.bytes,
		&method_info
	);

	StringNameStorage signal_name;
	StringNameStorage sig_arg_name;
	init_string_name(&signal_name, "dialog_dismissed");
	init_string_name(&sig_arg_name, "action_name");

	GDExtensionPropertyInfo sig_arg;
	memset(&sig_arg, 0, sizeof(sig_arg));
	sig_arg.type = GDEXTENSION_VARIANT_TYPE_STRING;
	sig_arg.name = (GDExtensionStringNamePtr)sig_arg_name.bytes;
	sig_arg.class_name = (GDExtensionStringNamePtr)str_type_name.bytes;

	f_classdb_register_signal(
		g_library,
		(GDExtensionConstStringNamePtr)class_name.bytes,
		(GDExtensionConstStringNamePtr)signal_name.bytes,
		&sig_arg,
		1
	);

	destroy_string_name(&sig_arg_name);
	destroy_string_name(&signal_name);
	destroy_string_name(&str_type_name);
	destroy_string_name(&arg1_name);
	destroy_string_name(&arg0_name);
	destroy_string_name(&method_name);
	destroy_string_name(&parent_name);
	destroy_string_name(&class_name);
}

static void deinitialize_scene_level(void *userdata, GDExtensionInitializationLevel p_level) {
	(void)userdata;
	(void)p_level;
}

GDExtensionBool hello_dialog_entry_init(
	GDExtensionInterfaceGetProcAddress p_get_proc_address,
	GDExtensionClassLibraryPtr p_library,
	GDExtensionInitialization *r_initialization
) {
	NSLog(@"[NativeHelloDialog] hello_dialog_entry_init called");

	g_get_proc = p_get_proc_address;
	g_library = p_library;

	f_classdb_register_class2 = (GDExtensionInterfaceClassdbRegisterExtensionClass2)p_get_proc_address("classdb_register_extension_class2");
	f_classdb_register_method = (GDExtensionInterfaceClassdbRegisterExtensionClassMethod)p_get_proc_address("classdb_register_extension_class_method");
	f_classdb_register_signal = (GDExtensionInterfaceClassdbRegisterExtensionClassSignal)p_get_proc_address("classdb_register_extension_class_signal");
	f_object_set_instance = (GDExtensionInterfaceObjectSetInstance)p_get_proc_address("object_set_instance");
	f_object_emit_signal = (EmitSignalFunc)p_get_proc_address("object_emit_signal");
	f_string_new_utf8 = (GDExtensionInterfaceStringNewWithUtf8Chars)p_get_proc_address("string_new_with_utf8_chars");
	f_string_name_new_utf8 = (GDExtensionInterfaceStringNameNewWithUtf8Chars)p_get_proc_address("string_name_new_with_utf8_chars");
	f_variant_destroy = (GDExtensionInterfaceVariantDestroy)p_get_proc_address("variant_destroy");
	f_get_variant_to_type = (GDExtensionInterfaceGetVariantToTypeConstructor)p_get_proc_address("get_variant_to_type_constructor");
	f_variant_get_ptr_destructor = (GDExtensionInterfaceVariantGetPtrDestructor)p_get_proc_address("variant_get_ptr_destructor");
	f_str_to_utf8 = (GDExtensionInterfaceStringToUtf8Chars)p_get_proc_address("string_to_utf8_chars");
	f_construct_obj = (GDExtensionInterfaceClassdbConstructObject)p_get_proc_address("classdb_construct_object");

	if (!f_classdb_register_class2 || !f_classdb_register_method || !f_classdb_register_signal ||
	    !f_variant_get_ptr_destructor || !f_get_variant_to_type) {
		NSLog(@"[NativeHelloDialog] Missing required GDExtension function pointers");
		return false;
	}

	f_string_destructor = f_variant_get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING);
	f_string_name_destructor = f_variant_get_ptr_destructor(GDEXTENSION_VARIANT_TYPE_STRING_NAME);

	r_initialization->minimum_initialization_level = GDEXTENSION_INITIALIZATION_SCENE;
	r_initialization->initialize = initialize_scene_level;
	r_initialization->deinitialize = deinitialize_scene_level;
	return true;
}