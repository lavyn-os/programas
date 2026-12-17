// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// As poucas funções da glib/gio/librsvg/cairo que a barra usa (API estável, declaradas à mão: assim o programa não
// precisa dos pacotes -dev delas). Tudo é ponteiro opaco.
#pragma once
extern "C" {
typedef void (*GCallback)();
void g_free(void *);
void g_object_unref(void *);
void *g_object_ref(void *);
unsigned long g_signal_connect_data(void *, const char *, GCallback, void *, void *, int);
void g_strfreev(char **);
void g_error_free(void *);
void *g_settings_new(const char *);
char *g_settings_get_string(void *, const char *);
char **g_settings_get_strv(void *, const char *);
int g_settings_get_boolean(void *, const char *);
void *g_settings_get_user_value(void *, const char *);
void *g_settings_get_value(void *, const char *);
unsigned long g_variant_n_children(void *);
void g_variant_get_child(void *, unsigned long, const char *, ...);
void g_variant_unref(void *);
int g_settings_set_string(void *, const char *, const char *);
int g_settings_set_boolean(void *, const char *, int);
int g_settings_set_strv(void *, const char *, const char *const *);
void *g_settings_schema_source_get_default();
void *g_settings_schema_source_lookup(void *, const char *, int);
void g_settings_schema_unref(void *);
void *g_desktop_app_info_new(const char *);
const char *g_app_info_get_display_name(void *);
int g_app_info_should_show(void *);
const char *g_app_info_get_id(void *);
const char *g_app_info_get_executable(void *);
const char *g_app_info_get_description(void *);
const char *const *g_desktop_app_info_get_keywords(void *);
void *g_app_info_get_icon(void *);
int g_app_info_launch_uris(void *, void *, void *, void **);
const char *const *g_desktop_app_info_list_actions(void *);
void g_desktop_app_info_launch_action(void *, const char *, void *);
const char *g_desktop_app_info_get_startup_wm_class(void *);
char ***g_desktop_app_info_search(const char *);
void *g_app_info_get_all();
void *g_app_info_get_all_for_type(const char *);                 // "Abrir com…" (lista de GAppInfo)
void *g_app_info_get_default_for_type(const char *, int);
void *g_app_info_monitor_get();
void g_list_free_full(void *, void (*)(void *));
void *g_list_append(void *, void *);
void g_list_free(void *);
char *g_icon_to_string(void *);
unsigned long g_themed_icon_get_type();
int g_type_check_instance_is_a(void *, unsigned long);
const char *const *g_themed_icon_get_names(void *);
void *g_file_icon_get_file(void *);
unsigned long g_file_icon_get_type();
char *g_file_get_path(void *);
void *g_file_new_for_uri(const char *);
void g_file_query_info_async(void *, const char *, int, int, void *, void (*)(void *, void *, void *), void *);
void *g_file_query_info_finish(void *, void *, void **);
unsigned g_file_info_get_attribute_uint32(void *, const char *);
void *g_file_monitor_directory(void *, int, void *, void **);
void *rsvg_handle_new_from_file(const char *, void **);
void *rsvg_handle_new_from_data(const unsigned char *, unsigned long, void **);
struct RetanguloRsvg { double x, y, width, height; };
int rsvg_handle_render_document(void *, void *, const RetanguloRsvg *, void **);
void *cairo_image_surface_create_for_data(unsigned char *, int, int, int, int);
void *cairo_create(void *);
void cairo_destroy(void *);
void cairo_surface_flush(void *);
void cairo_surface_destroy(void *);
}
