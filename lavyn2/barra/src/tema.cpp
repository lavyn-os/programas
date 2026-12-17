// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "tema.h"
#include "ajudante.h"
#include "glib.h"
#include <KWindowEffects>
#include <QCoreApplication>
#include <QFileInfo>
#include <QCryptographicHash>
#include <QDir>
#include <QFile>
#include <QFont>
#include <QGuiApplication>
#include <QImageReader>
#include <QJsonDocument>
#include <QJsonObject>
#include <QHash>
#include <QRegularExpression>
#include <algorithm>
#include <cmath>
#include <QProcess>
#include <QImage>
#include <QPointer>
#include <QScreen>
#include <thread>
#include <QSaveFile>
#include <QUrl>
#include <sys/stat.h>

void *ajustesSeHouver(const char *esquema)
{
    void *fonte = g_settings_schema_source_get_default();
    void *e = fonte ? g_settings_schema_source_lookup(fonte, esquema, 1) : nullptr;
    if (!e)
        return nullptr;
    g_settings_schema_unref(e);
    return g_settings_new(esquema);
}

QString textoDoAjuste(void *ajustes, const char *chave)
{
    if (!ajustes)
        return {};
    char *t = g_settings_get_string(ajustes, chave);
    QString r = QString::fromUtf8(t);
    g_free(t);
    return r;
}

static QString primeiraLinha(const QString &arquivo)
{
    QFile f(QDir::homePath() + arquivo);
    return f.open(QIODevice::ReadOnly) ? QString::fromUtf8(f.readAll()).trimmed() : QString();
}

Tema::Tema(QObject *pai) : QObject(pai)
{
    m_ajustes = ajustesSeHouver("org.gnome.desktop.interface");
    m_fundo = ajustesSeHouver("org.gnome.desktop.background");
    m_logo.setSingleShot(true);
    m_logo.setInterval(60);
    connect(&m_logo, &QTimer::timeout, this, &Tema::ler);
    m_vidro.setSingleShot(true);
    connect(&m_vidro, &QTimer::timeout, this, [this] {
        ++m_tentativasVidro;
        ler();
    });
    for (void *a : {m_ajustes, m_fundo})
        if (a)
            g_signal_connect_data(a, "changed", GCallback(+[](void *, const char *, void *t) {
                static_cast<Tema *>(t)->m_logo.start(); }), this, nullptr, 0);
    const QString casa = QDir::homePath();
    for (const QString &p : {casa + "/.cache/lavyn", casa + "/.config/lavyn", casa + "/.config"})
        if (QDir(p).exists())
            m_vigia.addPath(p);
    if (QFile::exists(casa + "/.config/formato-icones.json"))
        m_vigia.addPath(casa + "/.config/formato-icones.json");
    // ~/.config é vigiado só por causa do formato-icones.json (que pode nascer depois): qualquer OUTRO arquivo criado
    // ali (todo programa que salva um ajuste) não relê o tema. Antes relia, em todos os programas ao mesmo tempo, na
    // linha da interface: era o engasgo geral ao abrir um programa pelo menu (auditoria de 07/12/2026)
    auto marca = [casa] { const QFileInfo f(casa + "/.config/formato-icones.json");
                          return f.exists() ? QString::number(f.lastModified().toMSecsSinceEpoch()) + '/' + QString::number(f.size()) : QString(); };
    m_marcaFormato = marca();
    connect(&m_vigia, &QFileSystemWatcher::directoryChanged, this, [this, casa, marca](const QString &pasta) {
        if (pasta == casa + "/.config") {
            const QString m = marca();
            if (m == m_marcaFormato) return;
            m_marcaFormato = m;
            const QString arq = casa + "/.config/formato-icones.json";
            if (!m.isEmpty() && !m_vigia.files().contains(arq)) m_vigia.addPath(arq);
        }
        m_logo.start();
    });
    connect(&m_vigia, &QFileSystemWatcher::fileChanged, &m_logo, QOverload<>::of(&QTimer::start));
    ler();
}

QString Tema::papel() const
{
    if (!qEnvironmentVariableIsEmpty("LAVYN_FUNDO"))
        return qEnvironmentVariable("LAVYN_FUNDO");
    QString u = m_escuro ? textoDoAjuste(m_fundo, "picture-uri-dark") : QString();
    if (u.isEmpty())
        u = textoDoAjuste(m_fundo, "picture-uri");
    if (!u.isEmpty())
        return QUrl(u).toLocalFile();
    // sem papel escolhido: as pílulas em 3D, o padrão do 2.0 (criador, 02/12/2026: "pílulas o papel de parede padrão")
    return qEnvironmentVariable("LAVYN2_PAPEIS", QStringLiteral("/usr/share/backgrounds/lavyn2")) + QStringLiteral("/lavyn2-3d-pilulas.jpg");
}

QString Tema::papelUrl() const { return QUrl::fromLocalFile(papel()).toString(); }

static QColor comAlfa(QColor c, double a)
{
    c.setAlphaF(a);
    return c;
}

// str(os.path.getmtime()) do Python: o número mais curto que volta ao mesmo valor
static QString dataComoPython(const QString &arquivo)
{
    struct stat s;
    if (stat(QFile::encodeName(arquivo).constData(), &s))
        return {};
    QString t = QString::number(double(s.st_mtim.tv_sec) + 1e-9 * s.st_mtim.tv_nsec, 'f', QLocale::FloatingPointShortest);
    return t.contains('.') ? t : t + ".0";
}

// o mesmo matugen do Lavyn, sem travar a tela; enquanto calcula valem as cores de reserva
void Tema::calcularPaleta(const QString &destino, const QString &img)
{
    const QString matugen = QStringLiteral("/usr/lib/lavyn/material-you/matugen");
    // nos programas (lavyn2/programas) não há o processo do sistema: valem as cores que o Shell já guardou
    if (m_calculando || !QFile::exists(matugen) || !Ajudante::eu()) return;
    m_calculando = true;
    const QString pasta = QDir::homePath() + "/.cache/lavyn", conf = pasta + "/matugen-vazio.toml";
    QDir().mkpath(pasta);
    QFile c(conf);
    if (!c.exists() && c.open(QIODevice::WriteOnly)) c.write("[config]\n\n[templates]\n");
    c.close();
    Ajudante::eu()->pedir({{"op", "cores"}, {"imagem", img}, {"conf", conf}, {"tipo", m_paleta}}, [this, destino](const QJsonObject &r) {
        const QJsonObject cores = QJsonDocument::fromJson(r["saida"].toString().toUtf8()).object()["colors"].toObject();
        m_calculando = false;
        if (cores.isEmpty()) return;                       // sem paleta: ficam as cores de reserva
        QJsonObject pal;
        for (const char *m : {"light", "dark"}) {
            QJsonObject x;
            for (auto it = cores.begin(); it != cores.end(); ++it)
                x[it.key()] = it.value().toObject()[QLatin1String(m)].toObject()["color"];
            pal[QLatin1String(m)] = x;
        }
        QSaveFile f(destino);
        if (f.open(QIODevice::WriteOnly)) { f.write(QJsonDocument(pal).toJson(QJsonDocument::Compact)); f.commit(); }
        ler();
    });
}


// a cor do programa (interface 5, criador 09/12/2026: "cada aplicativo tem sua cor"): a cor mais viva do ícone dele
static QColor corDoIcone(const QString &id)
{
    static QHash<QString, QColor> visto;
    if (visto.contains(id)) return visto.value(id);
    // escolhidas à mão (criador, 09/12/2026): a Galeria em vermelho (ícone também) e a Transmissão em grafite
    static const QHash<QString, QColor> amao{
        {QStringLiteral("org.lavyn.Momentyn"), QColor(0xD3, 0x2F, 0x2F)},   // vermelho (criador, 09/12)
        {QStringLiteral("org.lavyn.Transmissao"), QColor(0x54, 0x5E, 0x6B)},
        {QStringLiteral("org.lavyn.Viagens"), QColor(0x0F, 0x8A, 0x7E)},    // o verde-mar do ícone (o âmbar era claro demais)
        {QStringLiteral("org.lavyn.Zelo"), QColor(0x00, 0x83, 0x8F)},       // azul-piscina da ilustração, sem rosa (criador, 09/12)
    };
    if (amao.contains(id)) { visto.insert(id, amao.value(id)); return amao.value(id); }
    QColor melhor;
    double nota = 0;
    QStringList dirs = {QStringLiteral("/usr/lib/lavyn2/icones/"),
                        QStringLiteral("/usr/share/icons/hicolor/scalable/apps/"),
                        QDir::homePath() + QStringLiteral("/.local/share/icons/hicolor/scalable/apps/")};
    const QString envIc = qEnvironmentVariable("LAVYN2_ICONES");
    if (!envIc.isEmpty()) dirs.prepend(envIc.endsWith('/') ? envIc : envIc + '/');
    for (const QString &d : dirs) {
        QFile f(d + id + QStringLiteral(".svg"));
        if (!f.open(QIODevice::ReadOnly)) continue;
        static const QRegularExpression re(QStringLiteral("#[0-9A-Fa-f]{6}\\b"));
        for (auto it = re.globalMatch(QString::fromUtf8(f.readAll())); it.hasNext();) {
            const QColor c(it.next().captured(0));
            float hh, s, l, a; c.getHslF(&hh, &s, &l, &a);
            const double n = s * (1.0 - std::abs(l - 0.45) * 1.6);
            if (n > nota) { nota = n; melhor = c; }
        }
        break;
    }
    if (melhor.isValid()) visto.insert(id, melhor);   // sem ícone ainda: tenta de novo na próxima leitura
    return melhor;
}

QString Tema::fonte() const
{
    return QGuiApplication::font().family();
}

void Tema::ler()
{
    const QString forcado = qEnvironmentVariable("LAVYN_TEMA");
    m_escuro = forcado.isEmpty() ? textoDoAjuste(m_ajustes, "color-scheme") == "prefer-dark" : forcado == "escuro";
    // PONTO ÚNICO da escolha de animações (10/12): ~/.config/lavyn/animacoes, gravado pelas Configurações =
    // expressivas (molas com quique) | padrao (molas sem quique) | reduzidas (só desbotar curto) | desligadas (na hora).
    // Sem esse arquivo vale o antigo ~/.config/lavyn/efeitos (sim/não); sem nenhum, expressivas com MemTotal ≥ 7,0 GiB.
    static const bool memoriaBoa = [] {
        QFile f(QStringLiteral("/proc/meminfo"));
        if (!f.open(QIODevice::ReadOnly)) return true;
        const QString l = QString::fromLatin1(f.readLine()).simplified();   // "MemTotal: 16310000 kB"
        const double kb = l.section(' ', 1, 1).toDouble();
        return kb <= 0 || kb >= 7.0 * 1024 * 1024;
    }();
    QString niv = primeiraLinha("/.config/lavyn/animacoes").toLower();
    niv.replace(QStringLiteral("ã"), QStringLiteral("a"));
    if (!QStringList{"expressivas", "padrao", "reduzidas", "desligadas"}.contains(niv)) {
        const QString ef = primeiraLinha("/.config/lavyn/efeitos").toLower();
        if (ef == "sim" || ef == "ligado") niv = QStringLiteral("expressivas");
        else if (ef == "nao" || ef == QStringLiteral("não") || ef == "desligado") niv = QStringLiteral("desligadas");
        else niv = memoriaBoa ? QStringLiteral("expressivas") : QStringLiteral("desligadas");
    }
    m_animacoes = niv;
    m_quique = niv == QLatin1String("expressivas");
    const bool desligados = niv == QLatin1String("desligadas");
    {   // as chaves de cada efeito M3E (ausente = padrão)
        QFile fj(QDir::homePath() + QStringLiteral("/.config/lavyn/efeitos-m3e.json"));
        const QJsonObject j = fj.open(QIODevice::ReadOnly) ? QJsonDocument::fromJson(fj.readAll()).object() : QJsonObject();
        auto chave = [&](const char *n) { return j.value(QLatin1String(n)).toBool(true); };
        m_efBrilho = chave("brilho_toque"); m_efEsticar = chave("esticar"); m_efZoom = chave("zoom_papel");
        m_efLuz = chave("luz_desbloquear"); m_efRelogio = chave("relogio_encolhe"); m_efOnda = chave("onda_carga");
    }
    {
        const QString pal = primeiraLinha("/.config/lavyn/paleta").toLower();
        m_paleta = QStringList{"tonal", "vibrante", "expressiva", "neutra", "fiel", "monocromatica"}.contains(pal) ? pal : QStringLiteral("tonal");
    }
    m_animar = !desligados && !(m_ajustes && !g_settings_get_boolean(m_ajustes, "enable-animations"));
    // os segundos: ligados por padrão no 2.0 (criador, 02/12/2026: "deixe os segundos por padrão"); se a pessoa escolheu
    // nas Configurações (o mesmo ajuste do sistema), vale a escolha dela
    if (!m_ajustes) m_segundos = true;
    else if (void *v = g_settings_get_user_value(m_ajustes, "clock-show-seconds")) { g_variant_unref(v); m_segundos = g_settings_get_boolean(m_ajustes, "clock-show-seconds"); }
    else m_segundos = true;
    // o nível do computador (o mesmo programa do 1.0, /usr/lib/lavyn/nivel, que a sessão carrega no ambiente) ou o
    // "Mínimo" escolhido no painel do 1.0 (~/.config/lavyn/desempenho): só esmaecer, sem movimento
    const QString des = primeiraLinha("/.config/lavyn/desempenho").toLower();
    m_minimo = qEnvironmentVariable("LAVYN_NIVEL") == "limitado" || des == "minimo" || des == QStringLiteral("mínimo")
        || m_animacoes == QLatin1String("reduzidas");
    const QString env = qEnvironmentVariable("LAVYN_SEM_VIDRO");
    const QString plat = QGuiApplication::platformName();
    const bool modoSoftware = qEnvironmentVariable("LAVYN2_QML_SOFTWARE") == QLatin1String("1")
        || qEnvironmentVariable("LAVYN_SHELL_LEVE") == QLatin1String("1")
        || qEnvironmentVariable("QT_QUICK_BACKEND") == QLatin1String("software")
        || qEnvironmentVariable("QMLSCENE_DEVICE") == QLatin1String("software")
        || plat == QLatin1String("offscreen") || plat == QLatin1String("minimal");
    const bool blurDisponivel = KWindowEffects::isEffectAvailable(KWindowEffects::BlurBehind);
    const bool wayland = plat.startsWith(QLatin1String("wayland"));
    // No Wayland, o registro do org_kde_kwin_blur_manager pode responder alguns ms depois do construtor:
    // nunca trava semVidro=true por corrida na inicialização; reconfere até o compositor anunciar o protocolo.
    bool semBlurNoCompositor = !blurDisponivel && !qEnvironmentVariableIsSet("LAVYN_ENSAIO_VIDRO");
    if (semBlurNoCompositor && wayland && !desligados && !modoSoftware && (env.isEmpty() || env == "0")) {
        if (m_tentativasVidro < 6) {
            semBlurNoCompositor = false;
            if (!m_vidro.isActive()) m_vidro.start(250);
        }
    } else if (blurDisponivel) {
        m_vidro.stop();
        m_tentativasVidro = 0;
    }
    semVidro = desligados || modoSoftware || !(env.isEmpty() || env == "0") || semBlurNoCompositor;
    // a Mica não depende do blur do KWin: só da placa (o desenho por software fica sólido) e da escolha da pessoa
    m_mica = !desligados && !modoSoftware && (env.isEmpty() || env == "0");
    if (m_escuro) {
        menu = comAlfa(QColor(27, 32, 35), .50);   // 10/12: mais transparente (criador)
        solido = QColor("#20262A"); texto = QColor("#E1E3E5"); sub = QColor("#C0C8CD"); pri = QColor("#8BD0EF");
        cont = QColor("#004D63"); onCont = QColor("#BCE9FF"); tonal = comAlfa(Qt::white, .08);
        tonalHover = comAlfa(Qt::white, .14); linha = comAlfa(QColor(192, 200, 205), .35);
        barra = QColor("#101417"); pilula = QColor("#2A3135");
        cartao = QColor("#1D2327"); claro = QColor("#2A3135"); onPri = QColor("#003546");
        secCont = QColor("#334A53"); onSecCont = QColor("#CFE6F1"); ter = QColor("#C5C2EA"); onTer = QColor("#2E2C4C");
        terCont = QColor("#444264"); onTerCont = QColor("#E3DFFF"); contBaixo = QColor("#171C1F");
        contMaisAlto = QColor("#30363A"); contorno = QColor("#8A9297");
    } else {
        menu = comAlfa(QColor(240, 244, 248), .50);
        solido = QColor("#EEF2F6"); texto = QColor("#191C1E"); sub = QColor("#41484D"); pri = QColor("#106681");
        cont = QColor("#BCE9FF"); onCont = QColor("#001F2A"); tonal = comAlfa(QColor(25, 28, 30), .07);
        tonalHover = comAlfa(QColor(25, 28, 30), .12); linha = comAlfa(QColor(65, 72, 77), .35);
        barra = QColor("#F7F9FC"); pilula = QColor("#DDE3E9");
        cartao = QColor("#E9EEF3"); claro = Qt::white; onPri = Qt::white;
        secCont = QColor("#CFE6F1"); onSecCont = QColor("#071E26"); ter = QColor("#5D5B7D"); onTer = Qt::white;
        terCont = QColor("#E3DFFF"); onTerCont = QColor("#1A1836"); contBaixo = QColor("#EFF4F8");
        contMaisAlto = QColor("#DEE3E7"); contorno = QColor("#70787D");
    }
    // a paleta do papel de parede, se o Shell já calculou (o protótipo não roda o matugen)
    const QString img = papel();
    const bool fixas = primeiraLinha("/.config/lavyn/cores") == "fixas" || !QFile::exists(img);
    // a variação Material You escolhida (10/12): "tonal" mantém a chave antiga (mesmo cache do Shell)
    const QString chave = (fixas ? QStringLiteral("fixas") : img + ':' + dataComoPython(img))
        + (m_paleta == QLatin1String("tonal") ? QString() : ':' + m_paleta);
    const QString md5 = QString::fromLatin1(QCryptographicHash::hash(chave.toUtf8(), QCryptographicHash::Md5).toHex().left(12));
    QFile f(QDir::homePath() + "/.cache/lavyn/shell-paleta-" + md5 + ".json");
    if (f.open(QIODevice::ReadOnly)) {
        const QJsonObject c = QJsonDocument::fromJson(f.readAll()).object().value(m_escuro ? "dark" : "light").toObject();
        auto cor = [&](const char *n) { return QColor(c.value(QLatin1String(n)).toString()); };
        if (cor("primary").isValid()) {
            barra = cor("surface"); pilula = cor("surface_container_highest");
            cartao = cor("surface_container"); claro = cor(m_escuro ? "surface_container_highest" : "surface_container_lowest"); onPri = cor("on_primary");   // a barra do 2.0 é opaca
            menu = comAlfa(cor("surface_container"), .50);
            solido = cor("surface_container_high"); texto = cor("on_surface"); sub = cor("on_surface_variant");
            pri = cor("primary"); cont = cor("primary_container"); onCont = cor("on_primary_container");
            tonal = comAlfa(texto, m_escuro ? .08 : .07); tonalHover = comAlfa(texto, m_escuro ? .14 : .12);
            linha = comAlfa(cor(m_escuro ? "outline_variant" : "outline"), m_escuro ? .6 : .45);
            secCont = cor("secondary_container"); onSecCont = cor("on_secondary_container");
            ter = cor("tertiary"); onTer = cor("on_tertiary"); terCont = cor("tertiary_container");
            onTerCont = cor("on_tertiary_container"); contBaixo = cor("surface_container_low");
            contMaisAlto = cor("surface_container_highest"); contorno = cor("outline");
            // sem carnaval (criador, 09/12/2026): do papel de parede, as superfícies ficam quase neutras e os
            // fundos tonais (pílulas, botão do menu, clima) bem suaves; a cor forte fica só no destaque (pri)
            auto calmo = [](QColor c, double f) { float h, sat, l, a; c.getHslF(&h, &sat, &l, &a); c.setHslF(h, sat * f, l, a); return c; };
            // discreta (criador, 09/12: "a interface tem que ser discreta… tá tudo colorido demais, não era assim"):
            // superfícies cinza neutro, fundos tonais com só um toque da cor, destaque mais contido
            for (QColor *c : {&barra, &pilula, &cartao, &claro, &solido, &contBaixo, &contMaisAlto})
                *c = calmo(*c, 0.0);
            menu = comAlfa(calmo(cor("surface_container"), 0.0), .50);   // 09/12: menos transparente (criador)
            for (QColor *c : {&cont, &secCont, &terCont})
                *c = calmo(*c, .22);
            if (m_paleta == QLatin1String("tonal") || m_paleta == QLatin1String("neutra")) pri = calmo(pri, .7);
            // monocromático (Android 17, 17/12): só cinzas, sem nenhuma cor; no escuro as superfícies descem um pouco mais
            if (m_paleta == QLatin1String("monocromatica")) {
                for (QColor *c : {&pri, &cont, &secCont, &terCont, &ter}) *c = calmo(*c, 0.0);
                if (m_escuro) for (QColor *c : {&barra, &cartao, &solido, &contBaixo}) *c = c->darker(118);
            }
        }
    } else
        calcularPaleta(f.fileName(), fixas ? QString() : img);
    // interface 5 (criador, 09/12/2026): nos programas, o papel de parede muda só a barra de título; o resto
    // fica na cor do ícone do programa, em tons do Material 3 (claro e escuro)
    // a barra de título quase sem cor (criador, 09/12): o cinza do papel com só um toque da cor dele
    { float h1, s1, l1, a1; cont.getHslF(&h1, &s1, &l1, &a1); tituloFundo = QColor::fromHslF(h1 < 0 ? 0 : h1, std::min<float>(s1, 0.10f), m_escuro ? 0.16f : 0.94f); }
    tituloTexto = texto;
    corPrograma = QColor();
    if (QCoreApplication::applicationName() != QLatin1String("lavyn2-barra") && !QGuiApplication::desktopFileName().isEmpty()
        && qEnvironmentVariable("LAVYN_COR_PAPEL") != QLatin1String("1")) {
        const QColor base = corDoIcone(QGuiApplication::desktopFileName());
        if (base.isValid()) {
            corPrograma = base;
            float hh, ss, ll, aa; base.getHslF(&hh, &ss, &ll, &aa);
            const double h = hh < 0 ? 0 : hh, s = std::min<double>(ss, 0.85);
            auto t = [h](double sat, double luz) { return QColor::fromHslF(h, std::clamp(sat, 0.0, 1.0), std::clamp(luz, 0.0, 1.0)); };
            if (!m_escuro) {
                pri = t(s, 0.40); onPri = QColor("#FFFFFF");
                cont = t(s * 0.9, 0.90); onCont = t(s, 0.16);
                secCont = t(s * 0.8, 0.92); onSecCont = t(s, 0.20);
                terCont = t(s * 0.6, 0.93); onTerCont = t(s, 0.20);
                barra = t(s * 0.5, 0.995); cartao = t(s * 0.75, 0.952); claro = t(s * 0.5, 0.985);
                solido = t(s * 0.5, 0.95); pilula = t(s * 0.6, 0.93); contBaixo = t(s * 0.6, 0.968); contMaisAlto = t(s * 0.5, 0.91);
            } else {
                // escuro profundo M3E: fundo mais escuro que os cartões (elevação = mais claro), neutros contidos
                const double n = std::min(s, 0.08);
                pri = t(std::min(s * 0.90, 0.85), 0.72); onPri = t(s, 0.12);
                cont = t(s * 0.45, 0.26); onCont = t(s * 0.5, 0.92);
                secCont = t(s * 0.30, 0.22); onSecCont = t(s * 0.4, 0.92);
                terCont = t(s * 0.24, 0.21); onTerCont = t(s * 0.4, 0.90);
                barra = t(n, 0.075); contBaixo = t(n, 0.095); cartao = t(n, 0.145); claro = t(n, 0.175);
                solido = t(n, 0.195); pilula = t(n * 1.1, 0.22); contMaisAlto = t(n, 0.23);
            }
            tonal = comAlfa(pri, 0.10); tonalHover = comAlfa(pri, 0.16);
        }
    }
    // programas sempre sólidos (criador, 09/12/2026: "vai ficar tudo sólido que tá quebrando demais"); vidro só no Shell
    if (semVidro || QCoreApplication::applicationName() != QLatin1String("lavyn2-barra"))
        menu = solido;
    // Publica a paleta ativa em ~/.cache/lavyn/tema-atual.json para a decoração KDecoration3 do KWin
    // adaptar barra de título, corpo e bordas exatamente ao tema (claro/escuro + Material You) da janela.
    {
        const QString arqTema = QDir::homePath() + QStringLiteral("/.cache/lavyn/tema-atual.json");
        const QJsonObject jTema{
            {QStringLiteral("escuro"), m_escuro},
            {QStringLiteral("comVidro"), !semVidro},
            {QStringLiteral("barra"), barra.name()},
            {QStringLiteral("cartao"), cartao.name()},
            {QStringLiteral("cont"), cont.name()},
            {QStringLiteral("pri"), pri.name()},
            {QStringLiteral("texto"), texto.name()},
            {QStringLiteral("sub"), sub.name()},
        };
        const QByteArray bytes = QJsonDocument(jTema).toJson(QJsonDocument::Compact);
        QFile antigo(arqTema);
        // só a BARRA publica (é a dona do tema): com todo programa gravando o mesmo arquivo, e todos vigiando a pasta,
        // dois que calculassem valores diferentes se regravavam sem parar e toda moldura repintava
        const bool dona = QCoreApplication::applicationName() == QLatin1String("lavyn2-barra");
        if (dona && (!antigo.open(QIODevice::ReadOnly) || antigo.readAll() != bytes)) {
            QDir().mkpath(QDir::homePath() + QStringLiteral("/.cache/lavyn"));
            QSaveFile sf(arqTema);
            if (sf.open(QIODevice::WriteOnly)) { sf.write(bytes); sf.commit(); }
        }
    }
    QString ic = qEnvironmentVariable("LAVYN_FORMATO_ICONES", textoDoAjuste(m_ajustes, "icon-theme"));
    if (ic.isEmpty())
        ic = "Lavyn2";
    // Formato adaptativo escolhido em Configurações / Boas-vindas (~/.config/formato-icones.json + icones-originais)
    QString formato = QStringLiteral("circle");
    const QString arqFormato = QDir::homePath() + QStringLiteral("/.config/formato-icones.json");
    if (QFile::exists(arqFormato) && !m_vigia.files().contains(arqFormato))
        m_vigia.addPath(arqFormato);
    if (QFile::exists(QDir::homePath() + QStringLiteral("/.config/lavyn/icones-originais"))) {
        formato = QStringLiteral("original");
    } else if (QFile ff(arqFormato); ff.open(QIODevice::ReadOnly)) {
        const QJsonObject jo = QJsonDocument::fromJson(ff.readAll()).object();
        const bool ativo = jo.value(QStringLiteral("ativo")).toBool(true);
        const QString f = jo.value(QStringLiteral("formato")).toString(QStringLiteral("circle"));
        if (!ativo || f == QLatin1String("original") || f == QLatin1String("livre"))
            formato = QStringLiteral("original");
        else if (f == QLatin1String("squircle") || f == QLatin1String("arredondado"))
            formato = QStringLiteral("squircle");
        else if (f == QLatin1String("square") || f == QLatin1String("quadrado"))
            formato = QStringLiteral("square");
        else
            formato = QStringLiteral("circle");
        // estilos A, B e C dos ícones do Lavyn (08/12/2026; campo "lume", gravado pelas Configurações). O C vai na cor
        // do tema, com as cores no nome: muda junto com o papel de parede. Os ícones de outros programas seguem a forma.
        const QString lume = jo.value(QStringLiteral("lume")).toString();
        // o estilo muda as cores; a forma continua a do formato adaptativo: "estilo-b~square", "estilo-c~circle:FUNDO:DESENHO"
        if (ativo && (lume == QLatin1String("estilo-a") || lume == QLatin1String("estilo-b")))
            formato = lume + QLatin1Char('~') + formato;
        else if (ativo && lume == QLatin1String("estilo-c"))
            formato = lume + QLatin1Char('~') + formato + QLatin1Char(':') + cont.name().mid(1) + QLatin1Char(':') + pri.name().mid(1);
    } else if (ic.contains(QLatin1String("Livre"))) {
        formato = QStringLiteral("original");
    } else if (ic.contains(QLatin1String("Quadrado"))) {
        formato = QStringLiteral("square");
    } else if (ic.contains(QLatin1String("Arredondado"))) {
        formato = QStringLiteral("squircle");
    }
    ic = ic.section('|', 0, 0) + '|' + formato;
    // a letra da faixa de cima: branca; escura só se o alto do papel for muito claro
    const QString luzDe = img + '|' + QString::number(QFileInfo(img).lastModified().toMSecsSinceEpoch());
    if (luzDe != m_luzDe) {                       // o papel só é decodificado quando ele (ou a data dele) muda
        m_luzDe = luzDe;
        QImageReader leitor(img);
        leitor.setScaledSize(QSize(32, 18));
        const QImage mini = leitor.read();
        double luz = 0;
        for (int x = 0; x < mini.width(); ++x) luz += qGray(mini.pixel(x, 0));
        m_topoClaro = mini.width() && luz / mini.width() > 196;
        m_luzPapel.clear();
        for (int y = 0; y < mini.height(); ++y) for (int x = 0; x < mini.width(); ++x) m_luzPapel << qGray(mini.pixel(x, y));
    }
    {   // o estilo da interface dos programas
        QString v = qEnvironmentVariable("LAVYN_INTERFACE");
        if (v.isEmpty()) {
            QFile fi(QDir::homePath() + QStringLiteral("/.config/lavyn/interface"));
            if (fi.open(QIODevice::ReadOnly)) v = QString::fromUtf8(fi.readAll()).trimmed();
        }
        m_interface = (v == QLatin1String("a") || v == QLatin1String("c")) ? v : QStringLiteral("b");
        // interface 3 "Diário" (referência do criador, 09/12): em teste, ligada por LAVYN_DIARIO=1 ou ~/.config/lavyn/diario
        m_diario = qEnvironmentVariableIntValue("LAVYN_DIARIO") == 1
            || QFile::exists(QDir::homePath() + QStringLiteral("/.config/lavyn/diario"));
        // interface 5 "Expressivo" (M3 Expressive, 09/12): em teste, LAVYN_EXPRESSIVO=1 ou ~/.config/lavyn/expressivo
        m_expressivo = qEnvironmentVariableIntValue("LAVYN_EXPRESSIVO") == 1
            || QFile::exists(QDir::homePath() + QStringLiteral("/.config/lavyn/expressivo"));
    }
    const bool outro = ic != m_icones;
    m_icones = ic;
    // mudou() só quando algo mudou de verdade: cada emissão reavalia todas as cores, símbolos e o vidro de tudo
    if (paletaFixa) paletaFixa(*this);
    if (QCoreApplication::applicationName() == QLatin1String("lavyn2-barra")) atualizarBorrado();
    const QByteArray agora = retrato();
    if (agora != m_retrato) {
        m_retrato = agora;
        Q_EMIT mudou();
    }
    if (outro)
        Q_EMIT iconesMudaram();
}

QByteArray Tema::retrato() const
{
    QByteArray r;
    for (const QColor &c : {barra, menu, solido, texto, sub, pri, cont, onCont, tonal, tonalHover, linha, pilula, cartao, claro, onPri,
                            secCont, onSecCont, ter, onTer, terCont, onTerCont, contBaixo, contMaisAlto, contorno, tituloFundo, tituloTexto, corPrograma})
        r += QByteArray::number(c.rgba(), 16) + ',';
    for (bool b : {m_minimo, m_escuro, m_animar, m_segundos, semVidro, m_topoClaro, m_quique, m_efBrilho, m_efEsticar, m_efZoom, m_efLuz, m_efRelogio, m_efOnda}) r += b ? '1' : '0';
    r += '|' + m_animacoes.toUtf8() + '|' + m_paleta.toUtf8();
    r += '|' + m_icones.toUtf8() + '|' + m_luzDe.toUtf8() + '|' + papel().toUtf8() + '|' + m_interface.toUtf8() + (m_diario ? "|d" : "") + (m_expressivo ? "|e" : "") + (m_mica ? "|m" : "");
    return r;
}

// ───── papel borrado (opção A, 10/12/2026) ─────
// Uma vez por papel e tamanho de tela: o papel recortado como na mesa (cobrir), reduzido a 1/8 e borrado.
// "borrado" = a barra (raio ~24 px a 1x); "mica" = menus e painéis (raio ~90 px). O QML amplia com suavização.
static void borrarCaixa(QImage &img, int r)
{
    if (r <= 0) return;
    const int l = img.width(), a = img.height();
    std::vector<int> soma(4);
    QImage tmp(img.size(), QImage::Format_ARGB32);
    for (int passo = 0; passo < 3; ++passo) {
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
void Tema::atualizarBorrado()
{
    if (!comMica()) return;
    const QString img = papel();
    QScreen *tela = QGuiApplication::primaryScreen();
    const QSize t = tela ? tela->size() : QSize(1920, 1080);
    const QFileInfo fi(img);
    const QString chave = img + '|' + QString::number(fi.lastModified().toMSecsSinceEpoch()) + '|'
        + QString::number(t.width()) + 'x' + QString::number(t.height()) + QStringLiteral("-v7");   // v7: vibrância 1,6 aprovada (11/12)
    if (chave == m_borradoDe) return;
    m_borradoDe = chave;
    const QString md5 = QString::fromLatin1(QCryptographicHash::hash(chave.toUtf8(), QCryptographicHash::Md5).toHex().left(12));
    const QString pasta = QDir::homePath() + QStringLiteral("/.cache/lavyn2");
    const QString arqB = pasta + "/papel-borrado-" + md5 + ".png", arqM = pasta + "/papel-mica-" + md5 + ".png";
    auto publicar = [this, arqB, arqM, chave] {
        if (chave != m_borradoDe) return;
        m_borradoUrl = QUrl::fromLocalFile(arqB).toString();
        m_micaUrl = QUrl::fromLocalFile(arqM).toString();
        Q_EMIT borradoMudou();
    };
    if (QFile::exists(arqB) && QFile::exists(arqM)) { publicar(); return; }
    QPointer<Tema> eu(this);
    const double fv = 1.6;   // 11/12 (criador aprovou: "a barra e o shell e menus tava bom"): menos cor do papel
    std::thread([eu, img, t, pasta, arqB, arqM, publicar, fv] {
        QImageReader r(img);
        r.setAutoTransform(true);
        const QSize o = r.size();
        const QSize alvo(std::max(16, t.width() / 8), std::max(9, t.height() / 8));
        QImage base;
        if (o.isValid()) {
            // cobrir: a mesma conta do PreserveAspectCrop da Mesa
            const QSize cob = o.scaled(alvo, Qt::KeepAspectRatioByExpanding);
            r.setScaledSize(cob);
            QImage q = r.read();
            if (!q.isNull()) base = q.copy((q.width() - alvo.width()) / 2, (q.height() - alvo.height()) / 2, alvo.width(), alvo.height());
        }
        if (base.isNull()) return;
        base = base.convertToFormat(QImage::Format_ARGB32);
        QImage b = base, m = base;
        borrarCaixa(b, 2);    // ~24 px na tela
        borrarCaixa(m, 6);    // ~90 px na tela
        vibrancia(b, fv); vibrancia(m, fv);   // menus e painéis também (criador, 10/12: "os menus tambem")   // a barra (b) com mais cor do papel: o criador pediu vibrance, não cinza
        QDir().mkpath(pasta);
        QSaveFile fb(arqB), fm(arqM);
        if (fb.open(QIODevice::WriteOnly) && b.save(&fb, "PNG")) fb.commit();
        if (fm.open(QIODevice::WriteOnly) && m.save(&fm, "PNG")) fm.commit();
        if (eu) QMetaObject::invokeMethod(eu.data(), publicar, Qt::QueuedConnection);
    }).detach();
}
