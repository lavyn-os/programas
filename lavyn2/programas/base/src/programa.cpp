// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "programa.h"
#include <QJsonDocument>
#include <QJsonObject>
#include "tipos.h"
#include "glib.h"
#include "icones.h"
#include "traducao.h"
#include "tamanho.h"
// tamanho da interface (QT_SCALE_FACTOR) antes do QGuiApplication: ver tamanho.h
static void lavynTamanho() { LavynTamanho::aplicar(); }
Q_CONSTRUCTOR_FUNCTION(lavynTamanho)
#include <KWindowEffects>
#include <KWindowShadow>
#include <QPlatformSurfaceEvent>
#include <QPainter>
#include <QPainterPath>
#include <QPointer>
#include <vector>
#include <thread>
#include <algorithm>
#include <QCryptographicHash>
#include <QImageReader>
#include <QScreen>
#include <QDBusConnection>
#include <QRegion>
#include <QDebug>
#include <QRegularExpression>
#include <QUrl>
#include <cmath>
#include <QDBusConnectionInterface>
#include <QDBusMessage>
#include <QDir>
#include <QFile>
#include <QEvent>
#include <QFileInfo>
#include <QDateTime>
#include <QProcessEnvironment>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QFile>
#include <QFont>
#include <QGuiApplication>
#include <QIcon>
#include <QSurfaceFormat>
#include <QQmlContext>
#include <QTimer>
#include <QUrl>
#include <QElapsedTimer>
#include <QQuickWindow>
#include <cstdio>
#include <unistd.h>

// Tremor ao arrastar a borda (fluidez R4, 08/12/2026): com escala fracionada (1,2) o Qt manda o tamanho novo da
// janela (wp_viewport) antes do quadro desse tamanho e o KWin mostra o quadro velho esticado. Aplicar o tamanho só
// depois da troca de quadro (opção do próprio Qt) caiu de 17,5% para 11% de quadros esticados no ensaio com mouse
// falso (Configurações, escala 1,2, 3 rodadas cada). Roda antes do main, porque precisa vir antes do QGuiApplication.
static void lavynAntesDoMain()
{
    if (!qEnvironmentVariableIsSet("QT_WAYLAND_RESIZE_AFTER_SWAP")) qputenv("QT_WAYLAND_RESIZE_AFTER_SWAP", "1");
}
Q_CONSTRUCTOR_FUNCTION(lavynAntesDoMain)

extern "C" int rsvg_handle_get_intrinsic_size_in_pixels(void *, double *, double *);
// um SVG inteiro (ilustrações) no tamanho pedido, sem deformar, pelo librsvg
QImage DesenhoSvg::requestImage(const QString &id, QSize *tamanho, const QSize &pedido)
{
    const QByteArray arq = QFile::encodeName(QUrl::fromPercentEncoding(id.toUtf8()));
    void *h = rsvg_handle_new_from_file(arq.constData(), nullptr);
    QImage img;
    if (h) {
        double w = 0, a = 0;
        if (!rsvg_handle_get_intrinsic_size_in_pixels(h, &w, &a) || w <= 0 || a <= 0) { w = 400; a = 200; }
        QSize t = QSizeF(w, a).toSize();
        if (pedido.width() > 0 || pedido.height() > 0)
            t = QSizeF(w, a).scaled(QSizeF(pedido.width() > 0 ? pedido.width() : 1e6, pedido.height() > 0 ? pedido.height() : 1e6), Qt::KeepAspectRatio).toSize();
        img = QImage(t.expandedTo(QSize(1, 1)), QImage::Format_ARGB32_Premultiplied);
        img.fill(Qt::transparent);
        void *s = cairo_image_surface_create_for_data(img.bits(), 0, img.width(), img.height(), int(img.bytesPerLine()));
        void *c = cairo_create(s);
        const RetanguloRsvg r{0, 0, double(img.width()), double(img.height())};
        rsvg_handle_render_document(h, c, &r, nullptr);
        cairo_destroy(c); cairo_surface_flush(s); cairo_surface_destroy(s); g_object_unref(h);
    }
    if (tamanho) *tamanho = img.size();
    return img;
}

// a mesma procura da barra (Ponte::simbolo): os símbolos do 2.0, a arte da barra, os do Shell e, por fim, o tema
QString Ponte::simbolo(const QString &nome, const QColor &cor) const
{
    QStringList pastas;
    if (!qEnvironmentVariableIsSet("LAVYN_ICONES")) {
        if (const QString p = qEnvironmentVariable("LAVYN2_PROGRAMAS"); !p.isEmpty())
            pastas << p + "/../tema/icons/Lavyn2/symbolic/todos" << p + "/../barra/arte";
    }
    pastas << qEnvironmentVariable("LAVYN_ICONES", "/usr/share/icons/Lavyn2/symbolic/todos:/usr/lib/lavyn2/arte:/usr/lib/lavyn/shell/icones").split(':', Qt::SkipEmptyParts);
    QString a;
    for (const QString &d : pastas)
        if (a.isEmpty() && QFile::exists(d + '/' + nome + ".svg")) a = d + '/' + nome + ".svg";
    if (a.isEmpty()) a = acharIcone(m_tema->temaDeIcones(), {nome}, 16);
    if (a.isEmpty()) return {};          // não existe: vazio (a imagem fica sem nada, sem aviso do Qt)
    return "image://mono/" + cor.name().mid(1) + '/' + QString::fromLatin1(QUrl::toPercentEncoding(a));
}

QString Ponte::iconeNovoOuDoTema(const QString &nome) const
{
    const QString n = iconeNovo(nome);
    return n.isEmpty() ? acharIcone(m_tema->temaDeIcones(), {nome}) : n;
}

QString Ponte::icone(const QString &nome) const
{
    const QString a = iconeNovoOuDoTema(nome);
    if (a.isEmpty()) return {};          // não existe: vazio, para o programa mostrar o símbolo de reserva
    return "image://app/" + m_tema->temaDeIcones() + '/' + QString::fromLatin1(QUrl::toPercentEncoding(a));
}

bool Ponte::temIcone(const QString &nome) const { return !iconeNovoOuDoTema(nome).isEmpty(); }

static QString vistos()
{
    const QString x = qEnvironmentVariable("XDG_CONFIG_HOME");
    return (x.isEmpty() ? QDir::homePath() + "/.config" : x) + "/lavyn/apresentacao.json";
}
bool Ponte::jaViu() const
{
    if (!qEnvironmentVariableIsEmpty("LAVYN_SEM_APRESENTACAO")) return true;
    QFile f(vistos());
    return f.open(QIODevice::ReadOnly) && QJsonDocument::fromJson(f.readAll()).object().value(m_id).toBool();
}
void Ponte::marcarVisto() const
{
    QFile f(vistos());
    QJsonObject o = f.open(QIODevice::ReadOnly) ? QJsonDocument::fromJson(f.readAll()).object() : QJsonObject();
    f.close();
    o[m_id] = true;
    QDir().mkpath(QFileInfo(f).absolutePath());
    QSaveFile s(vistos());
    if (s.open(QIODevice::WriteOnly)) { s.write(QJsonDocument(o).toJson()); s.commit(); }
}
QString Ponte::ilustracao(const QString &nome) const
{
    QStringList pastas = qEnvironmentVariable("LAVYN_ILUSTRACOES").split(':', Qt::SkipEmptyParts);
    pastas << "/usr/share/lavyn/ilustracoes";
    for (const QString &p : pastas)
        for (const QString &n : {nome + (m_tema->m_escuro ? "-escuro" : "") + ".svg", nome + ".svg"})
            if (QFile::exists(p + '/' + n)) return "image://svg/" + QString::fromLatin1(QUrl::toPercentEncoding(p + '/' + n));
    return {};
}

namespace {
struct EstadoSuperficie {
    bool temVidro = false, vidroLigado = false;
    int vidroRaio = 14, vidroAltura = 0;
    bool temSombra = false, sombraLigada = false, sombraFoco = true;
    int sombraRaio = 14;
};

struct ConjuntoTiles {
    KWindowShadowTile::Ptr tl, t, tr, l, r, bl, b, br;
};

static ConjuntoTiles montarTiles(int raio, bool foco)
{
    const int f = Ponte::SOMBRA_FOLGA, n = 2 * raio + 1, c = f + raio;
    const QImage im = Ponte::desenharSombra(n, n, raio, foco);
    auto peca = [&](int x, int y, int l, int a) {
        auto tile = KWindowShadowTile::Ptr::create();
        tile->setImage(im.copy(x, y, l, a));
        tile->create();
        return tile;
    };
    return {peca(0, 0, c, c), peca(c, 0, 1, c), peca(c + 1, 0, c, c),
            peca(0, c, c, 1), peca(c + 1, c, c, 1),
            peca(0, c + 1, c, c), peca(c, c + 1, 1, c), peca(c + 1, c + 1, c, c)};
}

static const ConjuntoTiles &tilesEmCache(int raio, bool foco)
{
    // As peças da sombra falam com o Wayland ao serem apagadas: uma tabela estática comum seria apagada no exit(),
    // depois que a conexão com a tela já fechou, e o programa caía ao sair (falha de segmentação, 09/12/2026).
    // A tabela fica no heap, é esvaziada no aboutToQuit (a conexão ainda aberta) e nunca é apagada no exit().
    static QHash<int, ConjuntoTiles> *cache = [] {
        auto *c = new QHash<int, ConjuntoTiles>;
        QObject::connect(qApp, &QCoreApplication::aboutToQuit, qApp, [c] { c->clear(); });
        return c;
    }();
    const int chave = (raio << 1) | (foco ? 1 : 0);
    auto it = cache->find(chave);
    if (it == cache->end())
        it = cache->insert(chave, montarTiles(raio, foco));
    return it.value();
}

static void aplicarVidroAgora(QQuickWindow *j, bool ligado, int raio, int altura = 0)
{
    if (!j || QGuiApplication::platformName() == QLatin1String("offscreen")) return;
    if (qgetenv("LAVYN_BLUR_KWIN") != "1") ligado = false;   // usa Mica estática; evita bugs de blur dinâmico no KWin
    QRegion r;
    // o tamanho da interface (QT_SCALE_FACTOR, tamanho.h) encolhe as medidas do Qt, mas o KWin lê a região na medida
    // real da superfície. A região inteira (com o canto) é montada já na medida real: multiplicar faixa por faixa
    // arredondava para fora e o desfoque passava do canto da janela — a "rebarba" (criador, 09/12)
    double fator = qEnvironmentVariable("QT_SCALE_FACTOR").toDouble();
    if (!(fator > 0)) fator = 1.0;
    const int l = int(std::floor(j->width() * fator)), alt = int(std::lround(altura * fator));   // 09/12: floor deixava 52 de 53 px (fresta sem desfoque)
    const int rr0 = int(std::ceil(raio * fator));
    // raio <= 0: região vazia = o KWin acompanha a janela inteira na GPU em 0 ms (ideal durante resize ou maximizada)
    // altura > 0 (interface 5, 09/12): o desfoque só na faixa da barra de título, com os cantos de cima redondos
    if (ligado && altura > 0 && raio <= 0) r = QRegion(0, 0, l, alt);
    if (ligado && raio > 0) {
        const int a = altura > 0 ? std::min(int(std::floor(j->height() * fator)), alt + rr0) : int(std::floor(j->height() * fator));
        if (l <= 0 || a <= 0) return;
        const int rr = std::clamp(rr0, 0, std::min(l, a) / 2);
        r = QRegion(0, rr, l, a - 2 * rr);
        for (int y = 0; y < rr; ++y) {
            // a faixa começa onde o círculo já cobre a linha inteira (para dentro, nunca para fora do canto)
            const double dy = rr - y;
            const int x = int(std::ceil(rr - std::sqrt(std::max(0.0, double(rr) * rr - dy * dy))));
            const int w = l - 2 * x;
            if (w > 0) {
                r += QRegion(x, y, w, 1);
                r += QRegion(x, a - y - 1, w, 1);
            }
        }
        if (altura > 0) r &= QRegion(0, 0, l, alt);
    }
    if (qEnvironmentVariableIsSet("LAVYN_DEPURAR_VIDRO")) qWarning() << "vidro" << ligado << raio << altura << j->size() << r.boundingRect();
    KWindowEffects::enableBlurBehind(j, ligado, r);
    // vibrância (10/12): cores de trás mais vivas, como no Mac (efeito "contraste" do KWin)
    KWindowEffects::enableBackgroundContrast(j, ligado, 1.0, 1.0, 1.7, r);
    j->requestUpdate();
}

static void aplicarSombraAgora(QQuickWindow *j, bool ligada, bool foco, int raio)
{
    if (!j) return;
    auto *s = j->findChild<KWindowShadow *>(QStringLiteral("sombraLavyn"));
    if (!ligada || QGuiApplication::platformName() == QLatin1String("offscreen")) {
        if (s && s->isCreated()) {
            s->destroy();
            j->requestUpdate();
        }
        return;
    }
    if (!j->isExposed() && !j->handle()) return;
    const QString chave = QStringLiteral("%1/%2").arg(foco).arg(raio);
    // 09/12/2026: sempre recria (antes, com a mesma chave, não pedia de novo; quando a superfície Wayland era
    // recriada a sombra ficava "criada" só no nome e sumia da janela — o "às vezes a sombra some")
    if (!s) {
        s = new KWindowShadow(j);
        s->setObjectName(QStringLiteral("sombraLavyn"));
    }
    if (s->isCreated()) s->destroy();
    // o canto da sombra na medida real (QT_SCALE_FACTOR, tamanho.h): sem isso o contorno fazia uma rebarba no canto
    const double fator = qEnvironmentVariable("QT_SCALE_FACTOR").toDouble();
    const ConjuntoTiles &t = tilesEmCache(fator > 0 ? int(std::lround(raio * fator)) : raio, foco);
    s->setTopLeftTile(t.tl);
    s->setTopTile(t.t);
    s->setTopRightTile(t.tr);
    s->setLeftTile(t.l);
    s->setRightTile(t.r);
    s->setBottomLeftTile(t.bl);
    s->setBottomTile(t.b);
    s->setBottomRightTile(t.br);
    const int f = Ponte::SOMBRA_FOLGA;
    s->setPadding(QMargins(f, f, f, f));
    s->setWindow(j);
    s->setProperty("chave", chave);
    s->create();
    j->requestUpdate();
}

class VigiaSuperficie : public QObject {
public:
    EstadoSuperficie st;
    explicit VigiaSuperficie(QQuickWindow *j) : QObject(j), m_j(j) {
        setObjectName(QStringLiteral("vigiaSuperficieLavyn"));
        j->installEventFilter(this);
    }
    bool eventFilter(QObject *o, QEvent *e) override {
        if (o != m_j) return QObject::eventFilter(o, e);
        // Só quando a superfície do Wayland NASCE de novo (janela mostrada, ou recriada pelo compositor) o vidro e a
        // sombra precisam ser refeitos. O Expose chega a CADA passo do redimensionar: refazer ali destruía e recriava a
        // sombra e reenviava o desfoque dezenas de vezes por segundo — era a trepidação do arraste (auditoria de 07/12).
        bool nasceu = false;
        if (e->type() == QEvent::PlatformSurface)
            nasceu = static_cast<QPlatformSurfaceEvent *>(e)->surfaceEventType() == QPlatformSurfaceEvent::SurfaceCreated;
        else if (e->type() == QEvent::Show)
            nasceu = true;
        else if (e->type() == QEvent::Expose && !m_exposta && m_j && m_j->isExposed())
            nasceu = true;                                   // o primeiro Expose depois de nascer (uma vez só)
        if (e->type() == QEvent::Expose && m_j) m_exposta = m_j->isExposed();
        if (e->type() == QEvent::Hide) m_exposta = false;
        if (nasceu && m_j) {
            QTimer::singleShot(0, m_j, [this] {
                if (!m_j || !m_j->isVisible()) return;
                if (st.temVidro) aplicarVidroAgora(m_j, st.vidroLigado, st.vidroRaio, st.vidroAltura);
                if (st.temSombra) {
                    if (auto *s = m_j->findChild<KWindowShadow *>(QStringLiteral("sombraLavyn")))
                        s->setProperty("chave", QString());
                    aplicarSombraAgora(m_j, st.sombraLigada, st.sombraFoco, st.sombraRaio);
                }
            });
        }
        return QObject::eventFilter(o, e);
    }
private:
    QPointer<QQuickWindow> m_j;
    bool m_exposta = false;
};

static VigiaSuperficie *vigiaDe(QQuickWindow *j)
{
    auto *v = static_cast<VigiaSuperficie *>(j->findChild<QObject *>(QStringLiteral("vigiaSuperficieLavyn")));
    return v ? v : new VigiaSuperficie(j);
}
}

void Ponte::vidro(QQuickWindow *j, bool ligado, int raio, int altura) const
{
    if (!j) return;
    if (m_tema->semVidro) ligado = false;
    // 10/12/2026 (criador: "em todos os apps quero esse efeito"): os programas usam a Mica desenhada por eles mesmos
    // (Janela.qml); o blur e o contraste do KWin ficam desligados. LAVYN_VIDRO_KWIN=1 volta o vidro antigo (teste).
    if (qgetenv("LAVYN_VIDRO_KWIN") != "1") ligado = false;
    auto *v = vigiaDe(j);
    v->st.temVidro = true;
    v->st.vidroLigado = ligado;
    v->st.vidroRaio = raio;
    v->st.vidroAltura = altura;
    aplicarVidroAgora(j, ligado, raio, altura);
}

// ───── a sombra da janela ─────
// As camadas, como o box-shadow da casca GTK: deslocamento para baixo, desfoque (o do CSS: sigma = desfoque/2),
// alargamento e opacidade. A primeira é o contorno de 1 px que separa a janela de um fundo branco.
namespace {
struct Camada { int dy; double desfoque; int alarga; double alfa; };
// mais forte em 03/12/2026 (criador: "Vitryn e alguns apps estão quase nada de sombra ou contorno nas bordas"): o contorno
// passa a se ver sobre fundo branco e a sombra de baixo dá o "levantado" da janela com foco
// 09/12/2026 (criador: "não quero mais contorno… deixe a sombra"): sem o contorno de 1 px, só o esfumado
const Camada COM_FOCO[] = {{5, 22, 0, .20}};   // 09/12: só a sombra larga e macia (a curta fazia um anel no canto)
const Camada SEM_FOCO[] = {{3, 16, 0, .12}};   // cabe na folga de 40 px (sem corte reto na ponta da sombra)

void desfocar(std::vector<float> &v, int l, int a, double sigma)
{
    if (sigma < .3) return;
    const int r = int(std::ceil(sigma * 3));
    std::vector<float> k(2 * r + 1), t(v.size());
    float soma = 0;
    for (int i = -r; i <= r; ++i) soma += k[i + r] = float(std::exp(-(i * i) / (2 * sigma * sigma)));
    for (float &x : k) x /= soma;
    for (int y = 0; y < a; ++y)
        for (int x = 0; x < l; ++x) {
            float s = 0;
            for (int i = -r; i <= r; ++i) { const int xx = x + i; if (xx >= 0 && xx < l) s += v[y * l + xx] * k[i + r]; }
            t[y * l + x] = s;
        }
    for (int y = 0; y < a; ++y)
        for (int x = 0; x < l; ++x) {
            float s = 0;
            for (int i = -r; i <= r; ++i) { const int yy = y + i; if (yy >= 0 && yy < a) s += t[yy * l + x] * k[i + r]; }
            v[y * l + x] = s;
        }
}
}

QImage Ponte::desenharSombra(int l, int a, int raio, bool foco)
{
    const int f = SOMBRA_FOLGA, L = l + 2 * f, A = a + 2 * f;
    std::vector<float> total(size_t(L) * A, 0.f);
    for (const Camada &c : foco ? COM_FOCO : SEM_FOCO) {
        QImage m(L, A, QImage::Format_Alpha8);
        m.fill(0);
        {
            QPainter p(&m);
            p.setRenderHint(QPainter::Antialiasing);
            p.setPen(Qt::NoPen);
            p.setBrush(Qt::black);
            const QRectF r = QRectF(f, f + c.dy, l, a).adjusted(-c.alarga, -c.alarga, c.alarga, c.alarga);
            p.drawRoundedRect(r, raio + c.alarga, raio + c.alarga);
        }
        std::vector<float> v(size_t(L) * A);
        for (int y = 0; y < A; ++y) { const uchar *s = m.constScanLine(y); for (int x = 0; x < L; ++x) v[y * L + x] = s[x] / 255.f; }
        desfocar(v, L, A, c.desfoque / 2);
        for (size_t i = 0; i < v.size(); ++i) total[i] = total[i] + float(c.alfa) * v[i] * (1 - total[i]);
    }
    QImage img(L, A, QImage::Format_ARGB32_Premultiplied);
    for (int y = 0; y < A; ++y) {
        QRgb *s = reinterpret_cast<QRgb *>(img.scanLine(y));
        for (int x = 0; x < L; ++x) { const int al = std::clamp(int(total[y * L + x] * 255 + .5f), 0, 255); s[x] = qRgba(0, 0, 0, al); }
    }
    // dentro da janela não há sombra (os cantos dela são transparentes: a sombra apareceria por eles)
    QPainter p(&img);
    p.setRenderHint(QPainter::Antialiasing);
    p.setCompositionMode(QPainter::CompositionMode_Clear);
    p.setPen(Qt::NoPen);
    p.setBrush(Qt::black);
    p.drawRoundedRect(QRectF(f, f, l, a), raio, raio);
    return img;
}

void Ponte::sombra(QQuickWindow *j, bool ligada, bool foco, int raio) const
{
    if (!j) return;
    auto *v = vigiaDe(j);
    v->st.temSombra = true;
    v->st.sombraLigada = ligada;
    v->st.sombraFoco = foco;
    v->st.sombraRaio = raio;
    aplicarSombraAgora(j, ligada, foco, raio);
}

// Desenho por software (sem placa): o graphicsApi() sozinho não basta — no modo sem janela (offscreen) e quando o Qt
// cai para o software ele continua dizendo OpenGL. Por isso conferimos também o modo pedido e a plataforma.
bool Ponte::software() const
{
    if (QQuickWindow::graphicsApi() == QSGRendererInterface::Software) return true;
    if (QQuickWindow::sceneGraphBackend() == QLatin1String("software")) return true;
    for (const char *v : {"QT_QUICK_BACKEND", "QMLSCENE_DEVICE"})
        if (qEnvironmentVariable(v) == QLatin1String("software")) return true;
    const QString p = QGuiApplication::platformName();
    return p == QLatin1String("offscreen") || p == QLatin1String("minimal");
}

// Portátil? O tipo do gabinete (SMBIOS: 8 portátil, 9 laptop, 10 notebook, 11 de mão, 14 subnotebook,
// 30 tablet, 31 conversível, 32 destacável) ou uma bateria do sistema. Sem nenhuma pista: computador de mesa.
// LAVYN_PORTATIL=1/0 força (ensaios e fotos).
bool Ponte::portatil() const
{
    const QByteArray f = qgetenv("LAVYN_PORTATIL");
    if (!f.isEmpty()) return f == "1";
    QFile tipo(QStringLiteral("/sys/class/dmi/id/chassis_type"));
    if (tipo.open(QIODevice::ReadOnly)) {
        const int t = tipo.readAll().trimmed().toInt();
        if (QList<int>{8, 9, 10, 11, 14, 30, 31, 32}.contains(t)) return true;
    }
    const QStringList fontes = QDir(QStringLiteral("/sys/class/power_supply")).entryList(QDir::Dirs | QDir::NoDotAndDotDot);
    for (const QString &n : fontes) {
        QFile tp(QStringLiteral("/sys/class/power_supply/") + n + QStringLiteral("/type")), es(QStringLiteral("/sys/class/power_supply/") + n + QStringLiteral("/scope"));
        const bool bateria = tp.open(QIODevice::ReadOnly) && tp.readAll().trimmed() == "Battery";
        const bool doAparelho = es.open(QIODevice::ReadOnly) && es.readAll().trimmed() == "Device";   // mouse/fone sem fio não conta
        if (bateria && !doAparelho) return true;
    }
    return false;
}

bool Ponte::temDecoracaoNativa() const
{
    // O título é do próprio programa, numa faixa só, com os controles dele integrados (criador, 07/12/2026: "esse normal
    // e avançado deveria integrar a barra de título… desde quando trocou pela do KDE eu não achei bacana"). A moldura do
    // KWin (lavyn2/decoracao) fica para os programas de terceiros; aqui ela só entra com LAVYN_MOLDURA_NATIVA=1 (teste).
    // 10/12/2026 (plano B do criador, "sumiu"): a moldura do KWin passa a ser o PADRÃO — o título desenhado pelo
    // programa deixava 1 px de fresta no topo com a escala 1,2. LAVYN_MOLDURA_NATIVA=0 volta ao título próprio (teste).
    return qgetenv("LAVYN_MOLDURA_NATIVA") != "0";
}

bool Ponte::foto(QQuickWindow *j, const QString &arquivo) const
{
    if (!j) return false;
    QImage im = j->grabWindow();
    // LAVYN_FOTO_SOMBRA=fundo (ex.: #FFFFFF): a janela com a mesma sombra que o KWin desenha, sobre esse fundo
    const QString fundo = qEnvironmentVariable("LAVYN_FOTO_SOMBRA");
    if (!fundo.isEmpty() && j->visibility() != QWindow::Maximized && j->visibility() != QWindow::FullScreen) {
        const qreal d = im.devicePixelRatio();
        im.setDevicePixelRatio(1);
        const int f = SOMBRA_FOLGA;
        QImage tudo(im.width() + 2 * f, im.height() + 2 * f, QImage::Format_ARGB32_Premultiplied);
        tudo.fill(QColor(fundo));
        QPainter p(&tudo);
        p.drawImage(0, 0, desenharSombra(im.width(), im.height(), int(14 * d), true));
        // os cantos redondos (no ensaio sem placa a janela sai com os cantos quadrados)
        QImage jr(im.size(), QImage::Format_ARGB32_Premultiplied);
        jr.fill(Qt::transparent);
        {
            QPainter q(&jr);
            q.setRenderHint(QPainter::Antialiasing);
            QPainterPath c;
            c.addRoundedRect(QRectF(0, 0, im.width(), im.height()), 14 * d, 14 * d);
            q.setClipPath(c);
            q.drawImage(0, 0, im);
        }
        p.drawImage(f, f, jr);
        p.end();
        return tudo.save(arquivo);
    }
    return im.save(arquivo);
}

Programa::Programa(const QString &id, const QString &nome)
    : ponte(&tema, id), m_id(id), m_servico("org.lavyn.Programas." + id.section('.', -1))
{
    // O compasso de quadros já vem do KWin no Wayland (wl_surface.frame); esperar também no swap EGL segurava 16 ms
    // por janela e causava trepidação no redimensionamento (mesma escolha da barra em barra/src/main.cpp).
    if (!qEnvironmentVariableIsSet("QSG_NO_VSYNC")) qputenv("QSG_NO_VSYNC", "1");
    // Animações (M3 Expressive, 10/12/2026): a escolha da pessoa em ~/.config/lavyn/animacoes vence; sem escolha,
    // 8 GB de memória ou mais = "expressivas", abaixo = "desligadas" (regra do criador). Kit.animacoes lê daqui.
    if (!qEnvironmentVariableIsSet("LAVYN_ANIMACOES")) {
        QString esc;
        QFile fa(QDir::homePath() + QStringLiteral("/.config/lavyn/animacoes"));
        if (fa.open(QIODevice::ReadOnly)) esc = QString::fromUtf8(fa.readLine()).trimmed().toLower();
        static const QStringList validas = {QStringLiteral("expressivas"), QStringLiteral("padrao"),
                                            QStringLiteral("reduzidas"), QStringLiteral("desligadas")};
        if (!validas.contains(esc)) {
            double kb = 0;
            QFile mi(QStringLiteral("/proc/meminfo"));
            if (mi.open(QIODevice::ReadOnly))
                for (const QByteArray &l : mi.readAll().split('\n'))
                    if (l.startsWith("MemTotal:")) { kb = l.simplified().split(' ').value(1).toDouble(); break; }
            // 8 GB anunciados aparecem como ~7,6 GiB no MemTotal (parte fica com a placa e o kernel)
            esc = (kb <= 0 || kb >= 7.0 * 1024 * 1024) ? QStringLiteral("expressivas") : QStringLiteral("desligadas");
        }
        qputenv("LAVYN_ANIMACOES", esc.toUtf8());
    }
    // Efeitos M3E (10/12/2026, Configurações > Shell): ~/.config/lavyn/efeitos-m3e.json e a paleta (tonal, vibrante,
    // expressiva, neutra, fiel); o Kit lê LAVYN_EFEITO_* e LAVYN_PALETA
    {
        QFile fe(QDir::homePath() + QStringLiteral("/.config/lavyn/efeitos-m3e.json"));
        if (fe.open(QIODevice::ReadOnly)) {
            const QJsonObject o = QJsonDocument::fromJson(fe.readAll()).object();
            for (const char *ch : {"esticar", "brilho_toque", "icones_tematicos"}) {
                const QByteArray var = "LAVYN_EFEITO_" + QByteArray(ch).toUpper();
                if (o.contains(QLatin1String(ch)) && !qEnvironmentVariableIsSet(var.constData()))
                    qputenv(var.constData(), o.value(QLatin1String(ch)).toBool() ? "1" : "0");
            }
        }
        QFile fp(QDir::homePath() + QStringLiteral("/.config/lavyn/paleta"));
        if (!qEnvironmentVariableIsSet("LAVYN_PALETA") && fp.open(QIODevice::ReadOnly))
            qputenv("LAVYN_PALETA", fp.readLine().trimmed().toLower());
    }
    if (qgetenv("LAVYN2_QML_SOFTWARE") == "1") {
        QQuickWindow::setGraphicsApi(QSGRendererInterface::Software);
    }
    qApp->setApplicationName(id.section('.', -1).toLower());
    qApp->setApplicationDisplayName(nome);
    qApp->setDesktopFileName(id);                         // o app_id da janela: a barra acha o ícone por ele
    tema.ler();                                           // interface 5 (09/12): agora com o id, a cor do ícone do programa
    // a tradução (inglês, espanhol, chinês; barra/src/traducao.h): o app já existe e o QML ainda não foi carregado
    ligarTraducao();
    QFont f;
    f.setFamilies({"Google Sans", "Google Sans Flex", "Roboto"});     // OFL, já no Lavyn; Roboto se faltar
    f.setPixelSize(14);
    f.setStyleStrategy(QFont::PreferAntialias);
    f.setHintingPreference(QFont::PreferNoHinting);   // 10/12: sem hinting, como o fontconfig (letra macia estilo Mac)
    qApp->setFont(f);
}

bool Programa::unico(const QStringList &args)
{
    QDBusConnection s = QDBusConnection::sessionBus();
    if (!s.isConnected()) return true;                       // sem barramento: abre assim mesmo
    // no ensaio de fotos (LAVYN_<NOME>_PRINTS) abre sempre aqui: não acorda nem toma o nome do programa já aberto
    for (const QString &v : QProcessEnvironment::systemEnvironment().keys())
        if (v.startsWith("LAVYN_") && v.endsWith("_PRINTS")) return true;
    if (s.registerService(m_servico)) {
        s.registerObject("/", this, QDBusConnection::ExportScriptableSlots);
        return true;
    }
    QDBusMessage m = QDBusMessage::createMethodCall(m_servico, "/", "org.lavyn.Programa", "Abrir");
    m << args;
    // espera até 3 s (PC fraco ainda abrindo a primeira cópia). Se o outro está vivo mas ocupado
    // (NoReply/Timeout), NÃO abre segunda cópia: ela não teria o nome no barramento e ficaria órfã.
    // Só abre aqui quando o outro sumiu de verdade (nome sem dono, processo morto).
    const QDBusMessage r = s.call(m, QDBus::Block, 3000);
    if (r.type() != QDBusMessage::ErrorMessage) return false;
    const QString e = r.errorName();
    if (e == QLatin1String("org.freedesktop.DBus.Error.NoReply")
        || e == QLatin1String("org.freedesktop.DBus.Error.Timeout")) return false;
    return true;
}

QStringList Programa::absolutos(const QStringList &args)
{
    QStringList r;
    for (const QString &a : args) {
        if (a.startsWith("--")) { r << a; continue; }
        const QUrl u(a);
        // só o que é arquivo vira caminho inteiro ("--novo texto": o "texto" fica como está)
        if (u.isLocalFile()) r << u.toLocalFile();
        // endereços com esquema (trash:///, recent:///, smb://…) passam como estão (10/12/2026: a lixeira da barra
        // virava "<pasta atual>/trash:" e o Arkyn não abria nada)
        else if (!u.scheme().isEmpty() && u.scheme().size() > 1 && a.contains(QLatin1String(":/"))) r << a;
        else if (QFileInfo::exists(a) || a.contains('/')) r << QFileInfo(a).absoluteFilePath();
        else r << a;
    }
    return r;
}

void Programa::Abrir(const QStringList &args)
{
    for (QWindow *w : QGuiApplication::topLevelWindows()) {
        // tira só o "minimizada": a janela que estava maximizada volta maximizada (o showNormal() a trazia em tamanho
        // normal; auditoria de 07/12). Quem traz para a frente de verdade é o KWin, pelo AtivarApp logo abaixo
        if (w && (w->windowStates() & Qt::WindowMinimized))
            w->setWindowStates(w->windowStates() & ~Qt::WindowMinimized);
    }
    Q_EMIT pedido(args);
    // No Wayland, requestActivate() de um app em segundo plano é ignorado pelo compositor sem token:
    // pede à barra/KWin para desminimizar e trazer a janela para o primeiro plano imediatamente.
    QTimer::singleShot(30, this, [id = m_id] {
        QDBusMessage m = QDBusMessage::createMethodCall(
            QStringLiteral("org.lavyn.Shell.Barra"),
            QStringLiteral("/org/lavyn/Shell/Barra"),
            QStringLiteral("org.lavyn.Shell.Barra"),
            QStringLiteral("AtivarApp"));
        m << id;
        QDBusConnection::sessionBus().asyncCall(m, 1000);
    });
}

bool Programa::carregar(const QString &uri, const QStringList &args)
{
    const QString icArq = ponte.iconeNovoOuDoTema(m_id);
    const QString icRes = icArq.isEmpty() && !ponte.reserva.isEmpty() ? ponte.iconeNovoOuDoTema(ponte.reserva) : icArq;
    if (!icRes.isEmpty()) qApp->setWindowIcon(QIcon(icRes));
    // a letra pelo FreeType, nítida (a mesma escolha da barra)
    QQuickWindow::setTextRenderType(QQuickWindow::NativeTextRendering);
    motor.addImageProvider("app", new Icones(false));
    motor.addImageProvider("mono", new Icones(true));
    motor.addImageProvider("svg", new DesenhoSvg);
    g_programaAtual = this;   // Tema, Ponte e Programa: singletons com tipo (base/src/tipos.h), não mais contexto
    motor.loadFromModule(uri, "Main");
    if (motor.rootObjects().isEmpty()) return false;
    if (!qEnvironmentVariableIsEmpty("LAVYN_QUADROS")) medirQuadros();
    QTimer::singleShot(0, this, [this, args] { Q_EMIT pedido(args); });
    return true;
}

// tempo desde o nascimento do processo (/proc/self/stat, campo 22), em ms; -1 se não der para ler
static qint64 msDesdeNascer()
{
    QFile f("/proc/self/stat");
    if (!f.open(QIODevice::ReadOnly)) return -1;
    const QByteArray l = f.readAll();
    const QList<QByteArray> c = l.mid(l.lastIndexOf(')') + 2).split(' ');
    QFile u("/proc/uptime");
    if (c.size() < 20 || !u.open(QIODevice::ReadOnly)) return -1;
    const double agora = u.readAll().split(' ').value(0).toDouble();
    return qint64((agora - c.at(19).toDouble() / sysconf(_SC_CLK_TCK)) * 1000.0);
}

// medida dos quadros nos ensaios (LAVYN_QUADROS=1), igual à da barra, mais o tempo até o primeiro quadro.
// Só para medir: nada muda sem a variável
void Programa::medirQuadros()
{
    for (QObject *o : motor.rootObjects()) {
        QList<QQuickWindow *> js = o->findChildren<QQuickWindow *>(Qt::FindChildrenRecursively);
        js << qobject_cast<QQuickWindow *>(o);
        for (QQuickWindow *j : js) {
            if (!j) continue;
            auto *ini = new QElapsedTimer, *ult = new QElapsedTimer;
            auto *primeiro = new bool(true);
            QObject::connect(j, &QQuickWindow::beforeRendering, j, [ini] { ini->start(); }, Qt::DirectConnection);
            QObject::connect(j, &QQuickWindow::frameSwapped, j, [ini, ult, j, primeiro, id = m_id] {
                if (*primeiro) { *primeiro = false; std::fprintf(stderr, "primeiro_quadro %s ms=%lld\n", qPrintable(id), (long long)msDesdeNascer()); }
                const qint64 d = ini->isValid() ? ini->nsecsElapsed() / 1000 : 0, i = ult->isValid() ? ult->restart() : (ult->start(), 0);
                if (i > 0 && i < 400) std::fprintf(stderr, "quadro %s intervalo=%lld desenho_us=%lld\n", qPrintable(j->objectName().isEmpty() ? QString::number(quintptr(j), 16) : j->objectName()), (long long)i, (long long)d);
            }, Qt::DirectConnection);
        }
    }
}


// O ícone do programa sem o disco branco e as sombras dele: o "miolo" que vai grande no topo das páginas (interface 5,
// criador 09/12/2026: "no lugar da ilustração, algo que lembre o ícone do programa"). Gravado uma vez em ~/.cache/lavyn.
QString Ponte::miolo() const
{
    const QString destino = QDir::homePath() + QStringLiteral("/.cache/lavyn/miolo-") + m_id + QStringLiteral(".svg");
    QString origem;
    if (qEnvironmentVariableIsSet("LAVYN_ICONES_DIR")) {
        const QString p = qEnvironmentVariable("LAVYN_ICONES_DIR") + '/' + m_id + QStringLiteral(".svg");
        if (QFile::exists(p)) origem = p;
    }
    if (origem.isEmpty()) origem = iconeNovo(m_id);
    if (origem.isEmpty() && !reserva.isEmpty()) origem = iconeNovo(reserva);
    if (origem.isEmpty()) {
        const QString h = QStringLiteral("/usr/share/icons/hicolor/scalable/apps/") + m_id + QStringLiteral(".svg");
        if (QFile::exists(h)) origem = h;
    }
    if (origem.isEmpty()) return {};
    const QFileInfo origInfo(origem), destInfo(destino);
    if (destInfo.exists() && destInfo.size() > 0 && destInfo.lastModified() >= origInfo.lastModified())
        return QUrl::fromLocalFile(destino).toString();
    QFile f(origem);
    if (!f.open(QIODevice::ReadOnly)) return {};
    QString s = QString::fromUtf8(f.readAll());
    static const QRegularExpression disco(QStringLiteral(
        "<circle cx=\"24\" cy=\"2[0-9.]+\" r=\"2[0-9.]+\" fill=\"(url\\(#amb\\)|url\\(#chave\\)|#fff|#FFF|#ffffff|#FFFFFF)\"\\s*/>"));
    s.remove(disco);
    QDir().mkpath(destInfo.absolutePath());
    QSaveFile o(destino);
    if (!o.open(QIODevice::WriteOnly)) return {};
    o.write(s.toUtf8());
    if (!o.commit()) return {};
    return QUrl::fromLocalFile(destino).toString();
}

// ───── Mica dos programas (10/12/2026) ─────
// A mesma chave e o mesmo arquivo da barra (Tema::atualizarBorrado): papel + data + tamanho da tela → md5.
// Se a barra já gerou, só aponta; senão gera igual (cobrir, 1/8, caixa raio 6 x3) numa thread separada.
static void borrarCaixaMica(QImage &img, int r)
{
    const int l = img.width(), a = img.height();
    QImage tmp(img.size(), QImage::Format_ARGB32);
    for (int passo = 0; passo < 3; ++passo)
        for (int dir = 0; dir < 2; ++dir) {
            const QImage &de = dir == 0 ? img : tmp;
            QImage &para = dir == 0 ? tmp : img;
            const int n = dir == 0 ? a : l, m = dir == 0 ? l : a;
            for (int i = 0; i < n; ++i) {
                auto px = [&](int k) { k = std::clamp(k, 0, m - 1); return dir == 0 ? de.pixel(k, i) : de.pixel(i, k); };
                int s0 = 0, s1 = 0, s2 = 0;
                for (int k = -r; k <= r; ++k) { const QRgb c = px(k); s0 += qRed(c); s1 += qGreen(c); s2 += qBlue(c); }
                const int d = 2 * r + 1;
                for (int k = 0; k < m; ++k) {
                    const QRgb c = qRgb(s0 / d, s1 / d, s2 / d);
                    if (dir == 0) para.setPixel(k, i, c); else para.setPixel(i, k, c);
                    const QRgb sai = px(k - r), entra = px(k + r + 1);
                    s0 += qRed(entra) - qRed(sai); s1 += qGreen(entra) - qGreen(sai); s2 += qBlue(entra) - qBlue(sai);
                }
            }
        }
}

// Vibrância (10/12/2026): saturação x1,7 depois do borrado, como no título; o fator encolhe por pixel
// para nenhum canal estourar (mantém o tom); nos quase cinza (c - L pequeno) quase não muda.
static void vibrancia(QImage &img, double f = 1.7)
{
    for (int y = 0; y < img.height(); ++y) {
        QRgb *l = reinterpret_cast<QRgb *>(img.scanLine(y));
        for (int x = 0; x < img.width(); ++x) {
            const int c[3] = {qRed(l[x]), qGreen(l[x]), qBlue(l[x])};
            const double L = 0.2126 * c[0] + 0.7152 * c[1] + 0.0722 * c[2];
            double k = f;
            for (int i = 0; i < 3; ++i) {
                const double d = c[i] - L;
                if (d > 0.5) k = std::min(k, (255.0 - L) / d);
                else if (d < -0.5) k = std::min(k, -L / d);
            }
            k = std::max(k, 1.0);
            int o[3];
            for (int i = 0; i < 3; ++i) o[i] = std::clamp(int(std::lround(L + (c[i] - L) * k)), 0, 255);
            l[x] = qRgba(o[0], o[1], o[2], qAlpha(l[x]));
        }
    }
}

Ponte::Ponte(Tema *tema, const QString &id) : m_tema(tema), m_id(id)
{
    if (m_tema) connect(m_tema, &Tema::mudou, this, &Ponte::atualizarMica);
    QTimer::singleShot(0, this, &Ponte::atualizarMica);
}

void Ponte::atualizarMica()
{
    // LAVYN_ENSAIO_MICA=1: só nas fotos offscreen (lá o Tema conta como sem placa)
    const bool ensaio = qgetenv("LAVYN_ENSAIO_MICA") == "1";
    if (!m_tema || (!ensaio && (!m_tema->comMica() || software()))) {
        if (!m_micaUrl.isEmpty()) { m_micaUrl.clear(); m_micaDe.clear(); Q_EMIT papelMicaMudou(); }
        return;
    }
    const QString img = QUrl(m_tema->papelUrl()).toLocalFile();
    QScreen *tela = QGuiApplication::primaryScreen();
    const QSize t = tela ? tela->size() : QSize(1920, 1080);
    const QString chave = img + '|' + QString::number(QFileInfo(img).lastModified().toMSecsSinceEpoch()) + '|'
        + QString::number(t.width()) + 'x' + QString::number(t.height()) + QStringLiteral("-v3");
    if (chave == m_micaDe) return;
    m_micaDe = chave;
    const QString md5 = QString::fromLatin1(QCryptographicHash::hash(chave.toUtf8(), QCryptographicHash::Md5).toHex().left(12));
    const QString pasta = QDir::homePath() + QStringLiteral("/.cache/lavyn2");
    const QString arq = pasta + "/papel-mica-" + md5 + ".png";
    QPointer<Ponte> eu(this);
    auto publicar = [eu, arq, chave] {
        if (!eu || chave != eu->m_micaDe) return;
        eu->m_micaUrl = QUrl::fromLocalFile(arq).toString();
        Q_EMIT eu->papelMicaMudou();
    };
    if (QFile::exists(arq)) { publicar(); return; }
    std::thread([eu, img, t, pasta, arq, publicar] {
        QImageReader r(img);
        r.setAutoTransform(true);
        const QSize o = r.size();
        const QSize alvo(std::max(16, t.width() / 8), std::max(9, t.height() / 8));
        if (!o.isValid()) return;
        r.setScaledSize(o.scaled(alvo, Qt::KeepAspectRatioByExpanding));
        QImage q = r.read();
        if (q.isNull()) return;
        QImage m = q.copy((q.width() - alvo.width()) / 2, (q.height() - alvo.height()) / 2, alvo.width(), alvo.height())
                       .convertToFormat(QImage::Format_ARGB32);
        borrarCaixaMica(m, 6);
        vibrancia(m, 2.4);   // 10/12: igual à barra (criador pediu vibrance nos menus)
        QDir().mkpath(pasta);
        QSaveFile f(arq);
        if (f.open(QIODevice::WriteOnly) && m.save(&f, "PNG")) f.commit();
        if (eu) QMetaObject::invokeMethod(eu.data(), publicar, Qt::QueuedConnection);
    }).detach();
}

QString Ponte::arte84(const QString &nome, const QString &fundo) const
{
    // só nomes simples (letras minúsculas e hífen): nada de caminho vindo de fora
    if (nome.isEmpty() || nome.size() > 40) return {};
    for (const QChar c : nome) if (!(c.isLower() && c.unicode() < 128) && c != QLatin1Char('-')) return {};
    if (!fundo.isEmpty() && fundo != QLatin1String("preto") && fundo != QLatin1String("textura")
        && fundo != QLatin1String("transparente")) return {};
    // "transparente" (17/12): a folha animada sem fundo, para o cartão colorido (WebP com transparência)
    const QString arq = fundo.isEmpty() ? nome + QStringLiteral(".png")
                      : fundo == QLatin1String("transparente") ? nome + QStringLiteral("-transparente-folha.webp")
                      : nome + '-' + fundo + QStringLiteral("-folha.jpg");
    QStringList pastas;
    const QString env = qEnvironmentVariable("LAVYN2_ARTE3D");
    if (!env.isEmpty()) pastas << env.split(':', Qt::SkipEmptyParts);
    pastas << QStringLiteral("/usr/lib/lavyn2/arte-3d");
    // nos ensaios (LAVYN2_PROGRAMAS = a pasta lavyn2/programas do projeto) a arte vem do projeto
    if (const QString prog = qEnvironmentVariable("LAVYN2_PROGRAMAS"); !prog.isEmpty()) pastas << prog + QStringLiteral("/../arte-3d");
    for (const QString &p : std::as_const(pastas))
        if (QFileInfo(p + '/' + arq).isFile()) return QUrl::fromLocalFile(p + '/' + arq).toString();
    return {};
}
