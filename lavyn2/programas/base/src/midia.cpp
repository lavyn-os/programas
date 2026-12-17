// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "midia.h"
#include "gst.h"
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QPainter>
#include <QQmlEngine>
#include <cmath>

static void iniciar()
{
    static bool feito = false;
    if (!feito) { gst_init(nullptr, nullptr); feito = true; }
}

bool temCamera()
{
    if (QDir("/dev").entryList({"video*"}, QDir::System).isEmpty()) return false;
    iniciar();
    void *f = gst_element_factory_find("v4l2src");
    if (f) gst_object_unref(f);
    return f;
}

void registrarMidia()
{
    qmlRegisterType<Tocador>("Lavyn.Midia", 1, 0, "Tocador");
    qmlRegisterType<Gravador>("Lavyn.Midia", 1, 0, "Gravador");
    qmlRegisterType<Camera>("Lavyn.Midia", 1, 0, "Camera");
}

// pega a próxima mensagem de fim, erro ou elemento; tipo: 0 nada, 1 fim, 2 erro, 3 elemento (s = a estrutura)
static int mensagem(void *el, const void **s, void **msg)
{
    void *bus = gst_element_get_bus(el);
    *msg = gst_bus_pop_filtered(bus, MSG_FIM | MSG_ERRO | MSG_ELEMENTO);
    gst_object_unref(bus);
    if (!*msg) return 0;
    *s = gst_message_get_structure(*msg);
    if (!*s) return 1;                                         // o fim não tem estrutura
    return qstrcmp(gst_structure_get_name(*s), "GstMessageError") == 0 ? 2 : 3;
}

// ───────── tocar ─────────
Tocador::Tocador(QObject *pai) : QObject(pai)
{
    m_relogio.setInterval(200);
    connect(&m_relogio, &QTimer::timeout, this, &Tocador::olhar);
    connect(this, &Tocador::arquivoMudou, this, [this] {
        parar();
        if (m_play) { gst_element_set_state(m_play, GST_NULL); gst_object_unref(m_play); m_play = nullptr; }
        m_pos = m_dur = 0;
        Q_EMIT mudou();
    });
}

Tocador::~Tocador()
{
    if (m_play) { gst_element_set_state(m_play, GST_NULL); gst_object_unref(m_play); }
}

void Tocador::alternar()
{
    iniciar();
    if (!m_play) {
        m_play = gst_element_factory_make("playbin", nullptr);
        if (!m_play) return;
        char *uri = gst_filename_to_uri(QFile::encodeName(m_arquivo).constData(), nullptr);
        g_object_set(m_play, "uri", uri, nullptr);
        g_free(uri);
        void *falso = gst_element_factory_make("fakesink", nullptr);    // só áudio: nada de janela de vídeo
        g_object_set(m_play, "video-sink", falso, nullptr);
    }
    if (m_fim) { gst_element_seek_simple(m_play, FORMATO_TEMPO, BUSCA_LIMPA | BUSCA_QUADRO, 0); m_fim = false; }
    m_tocando = !m_tocando;
    gst_element_set_state(m_play, m_tocando ? GST_TOCANDO : GST_PAUSADO);
    if (m_tocando) m_relogio.start(); else m_relogio.stop();
    Q_EMIT mudou();
}

void Tocador::ir(double seg)
{
    if (!m_play) { alternar(); alternar(); }                  // prepara parado para poder buscar
    if (m_play) gst_element_seek_simple(m_play, FORMATO_TEMPO, BUSCA_LIMPA | BUSCA_QUADRO, int64_t(seg * 1e9));
    m_pos = seg; m_fim = false;
    Q_EMIT mudou();
}

void Tocador::parar()
{
    if (m_play && m_tocando) gst_element_set_state(m_play, GST_PAUSADO);
    m_tocando = false;
    m_relogio.stop();
    Q_EMIT mudou();
}

void Tocador::olhar()
{
    if (!m_play) return;
    int64_t p = 0, d = 0;
    if (gst_element_query_position(m_play, FORMATO_TEMPO, &p)) m_pos = p / 1e9;
    if (gst_element_query_duration(m_play, FORMATO_TEMPO, &d)) m_dur = d / 1e9;
    const void *s; void *msg;
    for (int t; (t = mensagem(m_play, &s, &msg));) {
        if (t == 1 || t == 2) { m_tocando = false; m_fim = true; m_relogio.stop(); if (m_dur > 0) m_pos = m_dur; }
        gst_mini_object_unref(msg);
    }
    Q_EMIT mudou();
}

// ───────── gravar ─────────
Gravador::Gravador(QObject *pai) : QObject(pai)
{
    for (int i = 0; i < 9; ++i) m_niveis << 0.0;
    m_relogio.setInterval(80);
    connect(&m_relogio, &QTimer::timeout, this, &Gravador::olhar);
    m_limite.setSingleShot(true);
    m_limite.setInterval(3000);                               // se o fim não chegar, fecha assim mesmo
    connect(&m_limite, &QTimer::timeout, this, &Gravador::encerrar);
}

double Gravador::segundos() const { return m_pipe ? (QDateTime::currentMSecsSinceEpoch() - m_inicio) / 1000.0 : 0; }

bool Gravador::comecar(const QString &arquivo)
{
    iniciar();
    cancelar();
    void *f = gst_element_factory_find("pipewiresrc");
    if (f) gst_object_unref(f);
    const QByteArray l = QByteArray(f ? "pipewiresrc" : "autoaudiosrc")
        + " ! queue ! audioconvert ! audioresample ! level name=nivel interval=80000000 post-messages=true"
          " ! audioconvert ! opusenc bitrate=32000 ! oggmux ! filesink name=saida";
    m_pipe = gst_parse_launch(l.constData(), nullptr);
    if (!m_pipe) return false;
    void *saida = gst_bin_get_by_name(m_pipe, "saida");
    g_object_set(saida, "location", QFile::encodeName(arquivo).constData(), nullptr);
    gst_object_unref(saida);
    if (gst_element_set_state(m_pipe, GST_TOCANDO) == GST_FALHOU) {
        gst_element_set_state(m_pipe, GST_NULL); gst_object_unref(m_pipe); m_pipe = nullptr;
        return false;
    }
    m_arquivo = arquivo;
    m_inicio = QDateTime::currentMSecsSinceEpoch();
    m_parando = false;
    m_relogio.start();
    Q_EMIT gravandoMudou();
    return true;
}

void Gravador::olhar()
{
    if (!m_pipe) return;
    const void *s; void *msg;
    for (int t; m_pipe && (t = mensagem(m_pipe, &s, &msg));) {
        if (t == 3 && qstrcmp(gst_structure_get_name(s), "level") == 0) {
            const ListaGValue *rms = static_cast<const ListaGValue *>(g_value_get_boxed(gst_structure_get_value(s, "rms")));
            double db = -INFINITY;
            for (unsigned i = 0; rms && i < rms->n; ++i) db = std::max(db, g_value_get_double(rms->valores + 24 * i));
            m_niveis.removeFirst();
            m_niveis << (std::isinf(db) ? 0.0 : std::clamp((db + 60) / 60, 0.0, 1.0));
        }
        gst_mini_object_unref(msg);
        if (t == 1 || t == 2) { encerrar(); return; }
    }
    Q_EMIT tique();
}

void Gravador::parar()
{
    if (!m_pipe || m_parando) return;
    m_parando = true;
    gst_element_send_event(m_pipe, gst_event_new_eos());
    m_limite.start();
}

void Gravador::cancelar()
{
    m_parando = false;
    if (!m_pipe) return;
    m_relogio.stop(); m_limite.stop();
    gst_element_set_state(m_pipe, GST_NULL); gst_object_unref(m_pipe); m_pipe = nullptr;
    Q_EMIT gravandoMudou();
}

void Gravador::encerrar()
{
    if (!m_pipe) return;
    const double seg = segundos();
    const bool avisar = m_parando;
    m_relogio.stop(); m_limite.stop();
    gst_element_set_state(m_pipe, GST_NULL); gst_object_unref(m_pipe); m_pipe = nullptr;
    m_parando = false;
    Q_EMIT gravandoMudou();
    if (avisar) Q_EMIT pronto(m_arquivo, QFileInfo(m_arquivo).size() > 200, seg);
}

// ───────── câmera ─────────
Camera::Camera(QQuickItem *pai) : QQuickPaintedItem(pai)
{
    m_relogio.setInterval(40);
    connect(&m_relogio, &QTimer::timeout, this, [this] {
        const QImage q = puxar(0);
        if (!q.isNull()) { m_quadro = q; update(); }
    });
}

bool Camera::ligar()
{
    iniciar();
    desligar();
    m_pipe = gst_parse_launch("v4l2src ! videoconvert ! video/x-raw,format=RGBA ! appsink name=foto max-buffers=1 drop=true sync=false", nullptr);
    if (!m_pipe) return false;
    m_sink = gst_bin_get_by_name(m_pipe, "foto");
    if (gst_element_set_state(m_pipe, GST_TOCANDO) == GST_FALHOU) { desligar(); return false; }
    m_relogio.start();
    Q_EMIT ligadaMudou();
    return true;
}

void Camera::desligar()
{
    m_relogio.stop();
    if (m_sink) { gst_object_unref(m_sink); m_sink = nullptr; }
    if (m_pipe) { gst_element_set_state(m_pipe, GST_NULL); gst_object_unref(m_pipe); m_pipe = nullptr; Q_EMIT ligadaMudou(); }
}

QImage Camera::puxar(uint64_t espera)
{
    if (!m_sink) return {};
    void *amostra = gst_app_sink_try_pull_sample(m_sink, espera);
    if (!amostra) return {};
    int w = 0, h = 0;
    const void *s = gst_caps_get_structure(gst_sample_get_caps(amostra), 0);
    gst_structure_get_int(s, "width", &w);
    gst_structure_get_int(s, "height", &h);
    QImage r;
    void *buf = gst_sample_get_buffer(amostra);
    GstMapInfo m{};
    if (w > 0 && h > 0 && gst_buffer_map(buf, &m, MAPA_LER)) {
        if (m.size >= size_t(w) * h * 4) r = QImage(m.data, w, h, w * 4, QImage::Format_RGBA8888).copy();
        gst_buffer_unmap(buf, &m);
    }
    gst_mini_object_unref(amostra);
    return r;
}

bool Camera::foto(const QString &arquivo)
{
    QImage q = puxar(1000000000ull);
    if (q.isNull()) q = m_quadro;
    return !q.isNull() && q.save(arquivo, "PNG");
}

void Camera::paint(QPainter *p)
{
    p->fillRect(boundingRect(), Qt::black);
    if (m_quadro.isNull()) return;
    // cobre a área toda (como o ContentFit.COVER do GTK)
    const QSizeF alvo = QSizeF(m_quadro.size()).scaled(size(), Qt::KeepAspectRatioByExpanding);
    p->setRenderHint(QPainter::SmoothPixmapTransform);
    p->drawImage(QRectF((width() - alvo.width()) / 2, (height() - alvo.height()) / 2, alvo.width(), alvo.height()), m_quadro);
}
