// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// As poucas funções do GStreamer que os programas usam (API estável, declaradas à mão como a glib da barra: o
// programa não precisa dos pacotes -dev). Tudo é ponteiro opaco, menos as duas estruturas públicas abaixo.
#pragma once
#include <cstdint>
extern "C" {
void gst_init(int *, char ***);
void *gst_parse_launch(const char *, void **);
void *gst_bin_get_by_name(void *, const char *);
void *gst_element_factory_make(const char *, const char *);
void *gst_element_factory_find(const char *);
int gst_element_set_state(void *, int);
int gst_element_send_event(void *, void *);
void *gst_event_new_eos();
void *gst_element_get_bus(void *);
void *gst_bus_pop_filtered(void *, unsigned);
const void *gst_message_get_structure(void *);
const char *gst_structure_get_name(const void *);
const void *gst_structure_get_value(const void *, const char *);
int gst_structure_get_int(const void *, const char *, int *);
int gst_element_query_position(void *, int, int64_t *);
int gst_element_query_duration(void *, int, int64_t *);
int gst_element_seek_simple(void *, int, int, int64_t);
void gst_object_unref(void *);
void gst_mini_object_unref(void *);
void *gst_app_sink_try_pull_sample(void *, uint64_t);
void *gst_sample_get_caps(void *);
void *gst_sample_get_buffer(void *);
const void *gst_caps_get_structure(const void *, unsigned);
struct GstMapInfo { void *memory; int flags; unsigned char *data; size_t size, maxsize; void *user_data[4]; void *reservado[4]; };
int gst_buffer_map(void *, GstMapInfo *, int);
void gst_buffer_unmap(void *, GstMapInfo *);
void g_object_set(void *, const char *, ...);
void *g_value_get_boxed(const void *);
double g_value_get_double(const void *);
char *gst_filename_to_uri(const char *, void **);
void g_free(void *);
}
// GValueArray (o "rms" do elemento level): n_values e o vetor de GValue de 24 bytes
struct ListaGValue { unsigned n; unsigned char *valores; };
enum { GST_NULL = 1, GST_PAUSADO = 3, GST_TOCANDO = 4, GST_FALHOU = 0 };
enum : unsigned { MSG_FIM = 1u << 0, MSG_ERRO = 1u << 1, MSG_ELEMENTO = 1u << 15 };
enum { FORMATO_TEMPO = 3, BUSCA_LIMPA = 1, BUSCA_QUADRO = 4, MAPA_LER = 1 };
