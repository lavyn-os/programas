// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Mesmas contas do comum.py: com_base (base dos programas de fora) e icone_igual (peso visual igual).
#include "icones.h"
#include "glib.h"
#include <QDir>
#include <QFile>
#include <QHash>
#include <QMutex>
#include <QPainter>
#include <QPainterPath>
#include <QStandardPaths>
#include <QUrl>
#include <QVector>
#include <algorithm>
#include <cmath>
#include <algorithm>
#include <cmath>

// 17/12/2026 (criador: "vetorize os ícones que estão borrados, aliás todos"): o vetor (scalable) ganha SEMPRE; entre
// as imagens, a que precisa ser esticada perde (esticar borra; encolher não): antes o PNG de 128 ganhava do SVG do mesmo
// programa e borrava na visão, no Alt+Tab e nos cartões grandes
struct PastaIcones { QString nome; int tam = 48; int escala = 1; bool escalavel = false;
    int dist(int t) const { if (escalavel) return -1; const int s = tam * escala; return s >= t ? s - t : (t - s) * 8; } };
struct TemaIcones { QStringList raizes; QList<PastaIcones> pastas; QStringList herda; };

static TemaIcones lerTema(const QString &nome)
{
    TemaIcones t;
    QStringList bases{QDir::homePath() + "/.icons"};
    for (const QString &d : QStandardPaths::standardLocations(QStandardPaths::GenericDataLocation))
        bases << d + "/icons";
    for (const QString &b : bases)
        if (QDir(b + '/' + nome).exists())
            t.raizes << b + '/' + nome;
    for (const QString &r : t.raizes) {
        QFile f(r + "/index.theme");
        if (!f.open(QIODevice::ReadOnly))
            continue;
        QString secao;
        QHash<QString, PastaIcones> achadas;
        QStringList ordem;
        while (!f.atEnd()) {
            const QString l = QString::fromUtf8(f.readLine()).trimmed();
            if (l.startsWith('[')) { secao = l.mid(1, l.size() - 2); continue; }
            const int i = l.indexOf('=');
            if (i < 0) continue;
            const QString k = l.left(i).trimmed(), v = l.mid(i + 1).trimmed();
            if (secao == "Icon Theme") {
                if (k == "Inherits") t.herda = v.split(',', Qt::SkipEmptyParts);
            } else {
                if (!achadas.contains(secao)) { ordem << secao; achadas[secao].nome = secao; }
                if (k == "Size") achadas[secao].tam = v.toInt();
                else if (k == "Scale") achadas[secao].escala = v.toInt();
                else if (k == "Type") achadas[secao].escalavel = v == "Scalable";
            }
        }
        for (const QString &o : ordem) t.pastas << achadas[o];
        break;
    }
    return t;
}

static QString noTema(const QString &tema, const QString &nome, int tam, QStringList &vistos)
{
    static QHash<QString, TemaIcones> temas;
    if (vistos.contains(tema)) return {};
    vistos << tema;
    if (!temas.contains(tema)) temas[tema] = lerTema(tema);
    const TemaIcones &t = temas[tema];
    QString melhor; int dist = 1 << 30;
    for (const PastaIcones &p : t.pastas) {
        const int d = p.dist(tam);
        if (d >= dist) continue;
        for (const QString &r : t.raizes)
            for (const char *ext : {".svg", ".png"}) {
                const QString a = r + '/' + p.nome + '/' + nome + ext;
                if (d < dist && QFile::exists(a)) { melhor = a; dist = d; }
            }
        if (dist < 0) break;          // achou o vetor: nada ganha dele
    }
    if (!melhor.isEmpty()) return melhor;
    for (const QString &h : t.herda) {
        const QString a = noTema(h.trimmed(), nome, tam, vistos);
        if (!a.isEmpty()) return a;
    }
    return {};
}

QString iconeNovo(const QString &nome)
{
    // no ensaio (LAVYN2_PROGRAMAS = lavyn2/programas do projeto) vale também a pasta lavyn2/icones do projeto: os
    // programas novos (Câmera, TV, Transmissão, Investimentos) ainda não estão no /usr do PC e a barra de título
    // mostrava um círculo vazio
    QStringList pastas = qEnvironmentVariable("LAVYN2_ICONES", "/usr/lib/lavyn2/icones").split(':', Qt::SkipEmptyParts);
    if (const QString p = qEnvironmentVariable("LAVYN2_PROGRAMAS"); !p.isEmpty()) pastas << p + "/../icones";
    for (const QString &d : pastas)
        if (const QString a = d + '/' + nome + ".svg"; QFile::exists(a)) return a;
    return {};
}

QString acharIcone(const QString &tema, const QStringList &nomes, int tam)
{
    static QMutex trava; QMutexLocker g(&trava);
    const QString temaBase = tema.section('|', 0, 0);
    for (const QString &n : nomes) {
        if (n.startsWith('/')) { if (QFile::exists(n)) return n; continue; }
        QStringList vistos;
        QString a = noTema(temaBase, n, tam, vistos);
        if (a.isEmpty()) a = noTema("hicolor", n, tam, vistos);
        if (!a.isEmpty()) return a;
        for (const char *ext : {".svg", ".png"})
            if (QFile::exists("/usr/share/pixmaps/" + n + ext)) return "/usr/share/pixmaps/" + n + ext;
    }
    return {};
}

static QImage renderizarSvgDados(const QByteArray &dados, int lado)
{
    if (dados.isEmpty()) return {};
    QImage img(lado, lado, QImage::Format_ARGB32_Premultiplied);
    img.fill(Qt::transparent);
    void *h = rsvg_handle_new_from_data(reinterpret_cast<const unsigned char *>(dados.constData()),
                                        static_cast<unsigned long>(dados.size()), nullptr);
    if (!h) return {};
    void *s = cairo_image_surface_create_for_data(img.bits(), 0, lado, lado, int(img.bytesPerLine()));
    void *c = cairo_create(s);
    const RetanguloRsvg r{0, 0, double(lado), double(lado)};
    rsvg_handle_render_document(h, c, &r, nullptr);
    cairo_destroy(c); cairo_surface_flush(s); cairo_surface_destroy(s); g_object_unref(h);
    return img;
}

// "estilo-b~square:…" → o estilo (cores) e a forma (o formato adaptativo)
static QString estiloDoTema(const QString &tema)
{
    const QString f = tema.section('|', 1, 1);
    return f.startsWith(QLatin1String("estilo-")) ? f : QString();
}

static QString formatoDoTema(const QString &tema)
{
    if (tema.contains('|')) {
        const QString f = tema.section('|', 1, 1);
        return f.startsWith(QLatin1String("estilo-")) ? f.section('~', 1).section(':', 0, 0) : f;
    }
    if (tema.contains("Livre") || QFile::exists(QDir::homePath() + "/.config/lavyn/icones-originais"))
        return QStringLiteral("original");
    if (tema.contains("Quadrado")) return QStringLiteral("square");
    if (tema.contains("Arredondado")) return QStringLiteral("squircle");
    return QStringLiteral("circle");
}

static QImage abrirLavynAdaptado(const QString &arquivo, const QString &tema, int lado)
{
    const QString formato = formatoDoTema(tema);
    // estilos A, B e C (08/12/2026, escolhidos nas Configurações): "estilo-a~FORMA", "estilo-b~FORMA" ou
    // "estilo-c~FORMA:FUNDO:DESENHO" (cores do tema sem o #). O desenho vem de icones/estilos/<x>/
    // (ferramentas/icones-estilos.py), com a forma do formato adaptativo; sem ele, o de hoje.
    if (const QString estilo = estiloDoTema(tema); !estilo.isEmpty()) {
        const QStringList partes = estilo.split(':');
        const QString est = partes.value(0).mid(7, 1);
        const QFileInfo fi(arquivo);
        QFile e(fi.absolutePath() + "/estilos/" + est + '/' + fi.fileName());
        // 10/12: sem desenho no estilo (a lixeira), segue para a moldura clássica com a MESMA forma — antes voltava
        // nulo e o ícone saía no círculo padrão, diferente dos outros da barra
        if (e.open(QIODevice::ReadOnly)) {
        QByteArray svg = e.readAll();
        if (partes.size() == 3) {
            svg.replace("#C0FFE0", '#' + partes[1].toLatin1());
            svg.replace("#C0FFE1", '#' + partes[2].toLatin1());
        }
        if (formato == QLatin1String("square") || formato == QLatin1String("squircle")) {
            const QByteArray rx = formato == QLatin1String("square") ? QByteArray("5.5") : QByteArray("12");
            svg.replace("<circle id=\"base\" cx=\"24\" cy=\"24\" r=\"23.5\"",
                        "<rect id=\"base\" x=\"0.5\" y=\"0.5\" width=\"47\" height=\"47\" rx=\"" + rx + "\"");
        }
        return renderizarSvgDados(svg, lado);
        }
    }
    if (formato == QLatin1String("circle") || !arquivo.endsWith(".svg", Qt::CaseInsensitive))
        return {};
    QFile f(arquivo);
    if (!f.open(QIODevice::ReadOnly)) return {};
    QByteArray svg = f.readAll();
    static const QByteArray baseCirculo(
        "<circle cx=\"24\" cy=\"24.6\" r=\"23.4\" fill=\"url(#amb)\"/>"
        "<circle cx=\"24\" cy=\"25\" r=\"22.4\" fill=\"url(#chave)\"/>"
        "<circle cx=\"24\" cy=\"23.4\" r=\"22.2\" fill=\"#fff\"/>");
    if (!svg.contains(baseCirculo)) return {};
    if (formato == QLatin1String("original")) {
        svg.replace(baseCirculo, QByteArray());
        svg.replace("translate(24 23.4) scale(.92) translate(-24 -24)",
                    "translate(24 24) scale(1.24) translate(-24 -24)");
    } else {
        const QByteArray rx = (formato == QLatin1String("square")) ? QByteArray("5.5") : QByteArray("12");
        const QByteArray moldura =
            "<rect x=\"1.2\" y=\"2.0\" width=\"45.6\" height=\"45.6\" rx=\"" + rx + "\" ry=\"" + rx + "\" fill=\"#000\" fill-opacity=\".11\"/>"
            "<rect x=\"1.8\" y=\"1.2\" width=\"44.4\" height=\"44.4\" rx=\"" + rx + "\" ry=\"" + rx + "\" fill=\"#fff\"/>";
        svg.replace(baseCirculo, moldura);
    }
    return renderizarSvgDados(svg, lado);
}

static QImage abrir(const QString &arquivo, int lado)
{
    if (!arquivo.endsWith(".svg", Qt::CaseInsensitive)) {
        QImage i(arquivo);
        return i.isNull() ? i : i.scaled(lado, lado, Qt::KeepAspectRatio, Qt::SmoothTransformation)
                                 .convertToFormat(QImage::Format_ARGB32_Premultiplied);
    }
    QImage img(lado, lado, QImage::Format_ARGB32_Premultiplied);
    img.fill(Qt::transparent);
    void *h = rsvg_handle_new_from_file(QFile::encodeName(arquivo).constData(), nullptr);
    if (!h) return {};
    void *s = cairo_image_surface_create_for_data(img.bits(), 0, lado, lado, int(img.bytesPerLine()));
    void *c = cairo_create(s);
    const RetanguloRsvg r{0, 0, double(lado), double(lado)};
    rsvg_handle_render_document(h, c, &r, nullptr);
    cairo_destroy(c); cairo_surface_flush(s); cairo_surface_destroy(s); g_object_unref(h);
    return img;
}

// 17/12 (criador: "o do Antigravity tá uma coisa estranha"): um ícone que já vem numa placa clara (squircle branco)
// ficava como um quadrado dentro do círculo; a placa sai e fica só o desenho. A placa é o claro opaco que encosta no
// meio das quatro bordas do desenho; tudo o que é claro e está ligado a ela vira transparente.
static void tirarPlaca(QImage &img)
{
    img = img.convertToFormat(QImage::Format_ARGB32);
    const int w = img.width(), h = img.height();
    int x0 = w, y0 = h, x1 = -1, y1 = -1;
    for (int y = 0; y < h; ++y)
        for (int x = 0; x < w; ++x)
            if (qAlpha(img.pixel(x, y)) > 40) { x0 = std::min(x0, x); x1 = std::max(x1, x); y0 = std::min(y0, y); y1 = std::max(y1, y); }
    if (x1 - x0 < 32 || y1 - y0 < 32) return;
    auto claro = [&](int x, int y) { const QRgb p = img.pixel(x, y);
        return qAlpha(p) > 200 && std::min({qRed(p), qGreen(p), qBlue(p)}) >= 215; };
    QVector<QPoint> sementes; int vistos = 0;
    const int in = 3;
    for (int k = 0; k <= 10; ++k) {
        const int mx = x0 + (x1 - x0) * (20 + 6 * k) / 100, my = y0 + (y1 - y0) * (20 + 6 * k) / 100;
        for (const QPoint q : {QPoint(mx, y0 + in), QPoint(mx, y1 - in), QPoint(x0 + in, my), QPoint(x1 - in, my)}) {
            ++vistos; if (claro(q.x(), q.y())) sementes << q; }
    }
    if (sementes.size() < vistos * 0.85) return;       // não é placa: o desenho encosta nas bordas
    QVector<uchar> marca(w * h, 0);
    QVector<QPoint> fila = sementes;
    for (const QPoint q : sementes) marca[q.y() * w + q.x()] = 1;
    while (!fila.isEmpty()) {
        const QPoint q = fila.takeLast();
        img.setPixel(q, qRgba(0, 0, 0, 0));
        for (const QPoint d : {QPoint(1, 0), QPoint(-1, 0), QPoint(0, 1), QPoint(0, -1)}) {
            const QPoint v = q + d;
            if (v.x() < 0 || v.y() < 0 || v.x() >= w || v.y() >= h || marca[v.y() * w + v.x()]) continue;
            const QRgb p = img.pixel(v);
            // a borda suave da placa (clara, ou o contorno fino e meio transparente, como o do ChatGPT) sai junto
            if (qAlpha(p) > 0 && (std::min({qRed(p), qGreen(p), qBlue(p)}) >= 200 || qAlpha(p) < 110)) { marca[v.y() * w + v.x()] = 1; fila << v; }
        }
    }
}

// 17/12 (criador escolheu "estrela no branco" para o Claude): um ícone que é uma placa QUADRADA de uma cor só com o
// desenho branco por cima (não uma roda, como o Chrome) perde a placa; o desenho branco ganha a cor da placa e vai
// para o círculo branco como os outros. A transparência vem do quanto o ponto é mais claro que a placa (borda suave).
static void tirarPlacaColorida(QImage &img)
{
    img = img.convertToFormat(QImage::Format_ARGB32);
    const int w = img.width(), h = img.height();
    int x0 = w, y0 = h, x1 = -1, y1 = -1;
    for (int y = 0; y < h; ++y)
        for (int x = 0; x < w; ++x)
            if (qAlpha(img.pixel(x, y)) > 40) { x0 = std::min(x0, x); x1 = std::max(x1, x); y0 = std::min(y0, y); y1 = std::max(y1, y); }
    const int lw = x1 + 1 - x0, lh = y1 + 1 - y0;
    if (lw < 96 || std::abs(lw - lh) > lw / 20) return;
    // cantos cheios: é placa quadrada (numa roda os cantos são transparentes)
    for (const QPoint q : {QPoint(x0 + lw / 10, y0 + lh / 10), QPoint(x1 - lw / 10, y0 + lh / 10),
                           QPoint(x0 + lw / 10, y1 - lh / 10), QPoint(x1 - lw / 10, y1 - lh / 10)})
        if (qAlpha(img.pixel(q)) < 220) return;
    const QColor placa = QColor::fromRgb(img.pixel(x0 + lw / 2, y0 + lh * 6 / 100));
    auto lum = [](QRgb p) { return .2126 * qRed(p) + .7152 * qGreen(p) + .0722 * qBlue(p); };
    const double lp = lum(placa.rgb());
    if (lp > 170) return;                                // placa clara: outra regra (tirarPlaca)
    int opacos = 0, claros = 0, perto = 0;
    double lmax = lp + 1;                                // o tom mais claro do desenho (o do Claude é creme)
    for (int y = y0; y <= y1; ++y)
        for (int x = x0; x <= x1; ++x) {
            const QRgb p = img.pixel(x, y);
            if (qAlpha(p) < 220) continue;
            ++opacos;
            if (std::min({qRed(p), qGreen(p), qBlue(p)}) > 200) { ++claros; lmax = std::max(lmax, lum(p)); }
            else if (std::abs(qRed(p) - placa.red()) + std::abs(qGreen(p) - placa.green()) + std::abs(qBlue(p) - placa.blue()) < 90) ++perto;
        }
    if (!opacos || claros < opacos * .03 || claros > opacos * .45 || claros + perto < opacos * .9) return;
    for (int y = 0; y < h; ++y)
        for (int x = 0; x < w; ++x) {
            const QRgb p = img.pixel(x, y);
            const double t = qAlpha(p) < 40 ? 0 : std::clamp((lum(p) - lp) / std::max(1.0, lmax - 8 - lp), 0.0, 1.0);
            img.setPixel(x, y, qRgba(placa.red(), placa.green(), placa.blue(), int(qAlpha(p) * t)));
        }
}

static QImage comBase(const QString &arquivo, const QString &tema)
{
    QImage img = abrir(arquivo, 256);
    const QString formato = formatoDoTema(tema);
    if (img.isNull() || formato == QLatin1String("original"))
        return img;
    const QString nome = arquivo.section('/', -1);
    bool lugar = false;
    for (const char *p : {"/apps/", "/pixmaps/", "/vitryn/", "/flatpak/", "/app-info/", "/.local/share/icons/"})
        lugar |= arquivo.contains(QLatin1String(p));
    if (!lugar || arquivo.contains("/icons/Lavyn") || nome.startsWith("lavyn") || nome.startsWith("org.lavyn.")
        || arquivo.contains("/icones-iniciais/") || nome.contains("-symbolic"))
        return img;
    if (formato == QLatin1String("circle")) { tirarPlaca(img); tirarPlacaColorida(img); }
    const QImage mini = img.scaled(96, 96, Qt::KeepAspectRatio, Qt::SmoothTransformation);
    int x0 = 999, y0 = 999, x1 = -1, y1 = -1, n = 0, claros = 0;
    for (int y = 0; y < mini.height(); ++y)
        for (int x = 0; x < mini.width(); ++x) {
            const QRgb p = mini.pixel(x, y);
            if (qAlpha(p) <= 40) continue;
            ++n; x0 = std::min(x0, x); x1 = std::max(x1, x); y0 = std::min(y0, y); y1 = std::max(y1, y);
            claros += .2126 * qRed(p) + .7152 * qGreen(p) + .0722 * qBlue(p) > 205;
        }
    if (!n) return img;
    const double cx = (x0 + x1 + 1) / 2., cy = (y0 + y1 + 1) / 2., f = double(mini.width()) / img.width();
    // nos estilos do Lavyn os ícones de outros programas ganham a forma do estilo: A círculo, B quadrado, C macio
    const bool quadrado = formato == QLatin1String("square");
    const bool redondo = formato == QLatin1String("circle");
    double escala;
    // 17/12 (criador: "google chrome também pode retirar" o aro branco): um ícone que JÁ é uma roda cheia (caixa
    // quadrada e o disco dentro dela todo opaco) ocupa o disco inteiro, sem o branco em volta
    bool roda = false;
    if (redondo && std::abs((x1 - x0) - (y1 - y0)) <= 3 && x1 - x0 >= 40) {
        const double r = (x1 + 1 - x0) / 2. - 1.5;
        int dentro = 0, cheios = 0;
        for (int y = y0; y <= y1; ++y)
            for (int x = x0; x <= x1; ++x)
                if (std::hypot(x + .5 - cx, y + .5 - cy) <= r) { ++dentro; cheios += qAlpha(mini.pixel(x, y)) > 200; }
        roda = dentro > 0 && double(cheios) / dentro >= .97;
    }
    if (roda)
        escala = 118 * 1.01 / ((x1 + 1 - x0) / 2.);
    else if (redondo) {
        double longe = 1;
        for (int y = 0; y < mini.height(); ++y)
            for (int x = 0; x < mini.width(); ++x)
                if (qAlpha(mini.pixel(x, y)) > 40)
                    longe = std::max(longe, std::hypot(std::abs(x + .5 - cx) + .5, std::abs(y + .5 - cy) + .5));
        // ícones adaptativos (17/12, criador: "deixa todos com a parte do centro do mesmo tamanho… o mesmo tamanho que o
        // Antigravity"): o lado maior do desenho fica com 68% do disco em todos; só encolhe se uma ponta passar de 94%
        // do raio (a estrela do Gemini ficava enorme porque antes só as pontas eram medidas; o ChatGPT ficava pequeno)
        const double lado = std::max(x1 + 1 - x0, y1 + 1 - y0);
        // largura E altura contam: a média das duas fica em 64% na tela; nenhum lado passa de 74%
        const double media = std::sqrt(double(x1 + 1 - x0) * double(y1 + 1 - y0));
        escala = std::min({236 * .64 / std::max(1.0, media), 236 * .72 / std::max(1.0, lado), 118 * .94 / longe});
    } else
        escala = 236 * .72 / std::max(x1 + 1 - x0, y1 + 1 - y0);
    QImage s(256, 256, QImage::Format_ARGB32_Premultiplied);
    s.fill(Qt::transparent);
    QPainter p(&s);
    p.setRenderHints(QPainter::Antialiasing | QPainter::SmoothPixmapTransform);
    const double raio = redondo ? 118 : quadrado ? 28 : 64;
    // Sombra suave da moldura (alinhada aos ícones do Lavyn 2.0)
    p.setPen(Qt::NoPen);
    p.setBrush(QColor(0, 0, 0, 26));
    p.drawRoundedRect(QRectF(8, 13, 240, 236), raio, raio);
    // 10/12 (criador): ícone branco (ex.: Antigravity) em cinza claro, não mais em preto — só para destacar o branco
    p.setBrush(QColor(double(claros) / n > .7 ? "#C4C8CE" : "#FFFFFF"));
    if (!roda) p.drawRoundedRect(QRectF(10, 8, 236, 236), raio, raio);
    QPainterPath clipe;
    clipe.addRoundedRect(QRectF(10, 8, 236, 236), raio, raio);
    p.setClipPath(clipe);
    p.translate(128, 126); p.scale(escala * f, escala * f); p.translate(-cx / f, -cy / f);
    p.drawImage(0, 0, img);
    return s;
}

static QImage igual(const QImage &img, int lado)
{
    int x0 = img.width(), y0 = img.height(), x1 = -1, y1 = -1; double tinta = 0;
    for (int y = 0; y < img.height(); ++y) {
        const QRgb *l = reinterpret_cast<const QRgb *>(img.constScanLine(y));
        for (int x = 0; x < img.width(); ++x) {
            const int a = qAlpha(l[x]);
            tinta += a / 255.;
            if (a > 24) { x0 = std::min(x0, x); x1 = std::max(x1, x); y0 = std::min(y0, y); y1 = std::max(y1, y); }
        }
    }
    if (x1 < x0) return img;
    const int cw = x1 - x0 + 1, ch = y1 - y0 + 1;
    double f = double(lado) / std::max(cw, ch);
    const double alvo = M_PI * std::pow(lado * .475, 2), area = tinta * f * f;
    if (area > alvo) f *= std::sqrt(alvo / area);
    const int nw = std::max(1, int(std::lround(cw * f))), nh = std::max(1, int(std::lround(ch * f)));
    QImage q(lado, lado, QImage::Format_ARGB32_Premultiplied);
    q.fill(Qt::transparent);
    QPainter p(&q);
    p.drawImage((lado - nw) / 2, (lado - nh) / 2,
                img.copy(x0, y0, cw, ch).scaled(nw, nh, Qt::IgnoreAspectRatio, Qt::SmoothTransformation));
    return q;
}

QImage Icones::requestImage(const QString &id, QSize *tamanho, const QSize &pedido)
{
    const int lado = pedido.width() > 0 ? pedido.width() : 40;
    const int i = id.indexOf('/');
    // 09/12/2026: o "|" entre o tema e o formato chega codificado (%7C); sem decodificar, o formato e o estilo
    // escolhidos nas Configurações nunca valiam (todo ícone ficava redondo e no estilo clássico)
    const QString antes = QUrl::fromPercentEncoding(id.left(i).toUtf8()), arquivo = QUrl::fromPercentEncoding(id.mid(i + 1).toUtf8());
    QImage r;
    if (m_mono) {
        r = abrir(arquivo, lado);
        if (!r.isNull() && antes.startsWith('t')) tingir(r, QColor('#' + antes.mid(1)));
        else if (!r.isNull()) {
            QPainter p(&r);
            p.setCompositionMode(QPainter::CompositionMode_SourceIn);
            p.fillRect(r.rect(), QColor('#' + antes));
        }
    } else if (arquivo.startsWith(QLatin1String("lixeira:"))) {
        const QString formato = formatoDoTema(antes);
        const QByteArray tr = (formato == QLatin1String("original"))
            ? QByteArray("translate(24 24) scale(1.24) translate(-24 -24)")
            : QByteArray("translate(24 23.4) scale(.92) translate(-24 -24)");
        QByteArray svg;
        if (arquivo == QLatin1String("lixeira:disco")) {
            if (formato == QLatin1String("square") || formato == QLatin1String("squircle")) {
                const QByteArray rx = (formato == QLatin1String("square")) ? QByteArray("5.5") : QByteArray("12");
                svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"48\" height=\"48\" viewBox=\"0 0 48 48\">"
                      "<rect x=\"1.2\" y=\"2.0\" width=\"45.6\" height=\"45.6\" rx=\"" + rx + "\" ry=\"" + rx + "\" fill=\"#000\" fill-opacity=\".11\"/>"
                      "<rect x=\"1.8\" y=\"1.2\" width=\"44.4\" height=\"44.4\" rx=\"" + rx + "\" ry=\"" + rx + "\" fill=\"#fff\"/></svg>";
            } else if (formato != QLatin1String("original")) {
                svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"48\" height=\"48\" viewBox=\"0 0 48 48\">"
                      "<defs><radialGradient id=\"amb\" cx=\"24\" cy=\"24.6\" r=\"23.4\" gradientUnits=\"userSpaceOnUse\"><stop offset=\".9\" stop-color=\"#000\" stop-opacity=\".10\"/><stop offset=\"1\" stop-color=\"#000\" stop-opacity=\"0\"/></radialGradient>"
                      "<radialGradient id=\"chave\" cx=\"24\" cy=\"25\" r=\"22.4\" gradientUnits=\"userSpaceOnUse\"><stop offset=\".93\" stop-color=\"#000\" stop-opacity=\".22\"/><stop offset=\"1\" stop-color=\"#000\" stop-opacity=\"0\"/></radialGradient></defs>"
                      "<circle cx=\"24\" cy=\"24.6\" r=\"23.4\" fill=\"url(#amb)\"/><circle cx=\"24\" cy=\"25\" r=\"22.4\" fill=\"url(#chave)\"/><circle cx=\"24\" cy=\"23.4\" r=\"22.2\" fill=\"#fff\"/></svg>";
            }
        } else if (arquivo == QLatin1String("lixeira:cesto")) {
            svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"48\" height=\"48\" viewBox=\"0 0 48 48\">"
                  "<defs><linearGradient id=\"ceu\" x1=\"0\" y1=\"10\" x2=\"0\" y2=\"38\" gradientUnits=\"userSpaceOnUse\"><stop offset=\"0\" stop-color=\"#00B0FC\"/><stop offset=\"1\" stop-color=\"#0D7DB3\"/></linearGradient></defs>"
                  "<g transform=\"" + tr + "\"><path d=\"M15.2 20.0h17.6l-1.1 13.7a4.2 4.2 0 0 1-4.2 3.8h-7a4.2 4.2 0 0 1-4.2-3.8Z\" fill=\"url(#ceu)\" fill-rule=\"evenodd\"/>"
                  "<path d=\"M21.3 25.0v7.5M26.7 25.0v7.5\" fill=\"none\" stroke=\"#fff\" stroke-width=\"2.3\" stroke-linecap=\"round\" stroke-linejoin=\"round\"/></g></svg>";
        } else if (arquivo == QLatin1String("lixeira:papeis")) {
            svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"48\" height=\"48\" viewBox=\"0 0 48 48\">"
                  "<g transform=\"" + tr + "\"><rect x=\"16.4\" y=\"14.4\" width=\"7.0\" height=\"7.2\" rx=\"1.8\" transform=\"rotate(-14 19.9 18.0)\" fill=\"#FFD166\"/>"
                  "<rect x=\"23.8\" y=\"13.8\" width=\"6.8\" height=\"7.4\" rx=\"1.8\" transform=\"rotate(13 27.2 17.5)\" fill=\"#7CE3B0\"/></g></svg>";
        } else if (arquivo == QLatin1String("lixeira:tampa")) {
            svg = "<svg xmlns=\"http://www.w3.org/2000/svg\" width=\"48\" height=\"48\" viewBox=\"0 0 48 48\">"
                  "<g transform=\"" + tr + "\"><rect x=\"13.5\" y=\"14.5\" width=\"21.0\" height=\"3.4\" rx=\"1.7\" fill=\"#00567E\"/>"
                  "<path d=\"M20.6 14.1a3.4 3.4 0 0 1 6.8 0\" fill=\"none\" stroke=\"#00567E\" stroke-width=\"2.4\" stroke-linecap=\"round\"/></g></svg>";
        }
        if (!svg.isEmpty()) r = renderizarSvgDados(svg, lado);
    } else {
        // 09/12/2026: o pacote também põe os ícones do Lavyn no hicolor; o desenho com forma e estilo vem sempre da
        // pasta do 2.0 (é lá que estão os estilos A/B/C), senão o formato escolhido não mudava nada
        QString arqLavyn = arquivo;
        if (!arquivo.contains("/lavyn2/icones/") && QFileInfo(arquivo).fileName().startsWith(QLatin1String("org.lavyn."))) {
            const QString d = qEnvironmentVariable("LAVYN_ICONES_DIR", QStringLiteral("/usr/lib/lavyn2/icones"));
            if (QFile::exists(d + '/' + QFileInfo(arquivo).fileName())) arqLavyn = d + '/' + QFileInfo(arquivo).fileName();
        }
        if (arqLavyn.contains("/lavyn2/icones/") || arqLavyn != arquivo) {
            r = abrirLavynAdaptado(arqLavyn, antes, lado);
            if (r.isNull()) r = abrir(arquivo, lado);         // círculo padrão ou ícone sem base circular
        } else if (const QImage b = comBase(arquivo, antes); !b.isNull())
            r = igual(b, lado);
    }
    if (r.isNull()) { r = QImage(lado, lado, QImage::Format_ARGB32_Premultiplied); r.fill(Qt::transparent); }
    if (tamanho) *tamanho = r.size();
    return r;
}

void tingir(QImage &img, const QColor &cor)
{
    // três casos: um ícone de uma cor só (os simbólicos claros, feitos para painel escuro) vira silhueta; um ícone com fundo
    // claro e desenho colorido (os nossos, em círculo branco) fica só com o desenho; um com fundo colorido e desenho claro
    // fica com o fundo e o desenho vazado
    img = img.convertToFormat(QImage::Format_ARGB32);
    double soma = 0, soma2 = 0, peso = 0, menor = 1;
    for (int y = 0; y < img.height(); ++y) {
        const QRgb *l = reinterpret_cast<const QRgb *>(img.constScanLine(y));
        for (int x = 0; x < img.width(); ++x) {
            const double a = qAlpha(l[x]) / 255.0, L = qGray(l[x]) / 255.0;
            soma += a * L; soma2 += a * L * L; peso += a; if (a > 0.5) menor = std::min(menor, L);
        }
    }
    const double media = peso > 0 ? soma / peso : 0, desvio = peso > 0 ? std::sqrt(std::max(0.0, soma2 / peso - media * media)) : 0;
    const int caso = desvio < 0.08 ? 0 : media > 0.6 ? 1 : 2;
    const QRgb c = cor.rgb();
    for (int y = 0; y < img.height(); ++y) {
        QRgb *l = reinterpret_cast<QRgb *>(img.scanLine(y));
        for (int x = 0; x < img.width(); ++x) {
            const double a = qAlpha(l[x]) / 255.0, L = qGray(l[x]) / 255.0;
            const double sai = caso == 0 ? a : caso == 1 ? a * qBound(0.0, ((1.0 - L) / std::max(0.15, 1.0 - menor) - 0.35) / 0.55, 1.0)
                                                         : a * (1.0 - 0.9 * std::pow(L, 1.6));
            l[x] = qRgba(qRed(c), qGreen(c), qBlue(c), qBound(0, int(sai * 255 + 0.5), 255));
        }
    }
    // sem a margem em volta: todos ocupam o mesmo espaço (o tamanho do sininho)
    QRect caixa;
    for (int y = 0; y < img.height(); ++y) {
        const QRgb *l = reinterpret_cast<const QRgb *>(img.constScanLine(y));
        for (int x = 0; x < img.width(); ++x) if (qAlpha(l[x]) > 24) caixa |= QRect(x, y, 1, 1);
    }
    if (caixa.isValid() && caixa.width() > 2 && caixa.height() > 2) {
        const int lado = std::max(caixa.width(), caixa.height());
        QImage q(lado, lado, QImage::Format_ARGB32);
        q.fill(Qt::transparent);
        QPainter p(&q);
        p.drawImage((lado - caixa.width()) / 2, (lado - caixa.height()) / 2, img, caixa.x(), caixa.y(), caixa.width(), caixa.height());
        p.end();
        img = q;
    }
    img = img.convertToFormat(QImage::Format_ARGB32_Premultiplied);
}
