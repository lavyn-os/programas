// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// A base de todo programa do Lavyn 2.0 em QML: letra, cores (o Tema da barra), ícones e um programa aberto uma vez só.
#pragma once
#include "tema.h"
#include <QColor>
#include <QQmlApplicationEngine>
#include <QQuickImageProvider>
#include <QQuickWindow>
#include <QStringList>

// O que as peças vindas da barra (Simbolo, Toque) pedem, com o mesmo nome, e o pouco que todo programa usa.
class Ponte : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool software READ software CONSTANT)
    // notebook (ou outro portátil) × computador de mesa: decide notebook ou monitor nas ilustrações; sem saber, mesa
    Q_PROPERTY(bool portatil READ portatil CONSTANT)
    // true quando a decoração nativa KDecoration3 do Lavyn está disponível (ou forçada via LAVYN_MOLDURA_NATIVA=1)
    Q_PROPERTY(bool temDecoracaoNativa READ temDecoracaoNativa CONSTANT)
    Q_PROPERTY(bool vidroNasJanelas READ vidroNasJanelas CONSTANT)
    Q_PROPERTY(QString iconeDoPrograma READ iconeDoPrograma CONSTANT)
    // Mica dos programas (10/12/2026): o papel de parede MUITO borrado (o mesmo cache da barra,
    // ~/.cache/lavyn2/papel-mica-*.png; gerado aqui igual se faltar). Vazio sem placa/leve: fica sólido.
    Q_PROPERTY(QString papelMica READ papelMica NOTIFY papelMicaMudou)
public:
    Ponte(Tema *tema, const QString &id);
    QString papelMica() const { return m_micaUrl; }
Q_SIGNALS:
    void papelMicaMudou();
public:
    QString reserva;                                 // o ícone do tema quando o programa ainda não tem o do 2.0
    Q_INVOKABLE QString simbolo(const QString &nome, const QColor &cor) const;
    QString iconeDoPrograma() const { return icone(reserva.isEmpty() || !iconeNovoOuDoTema(m_id).isEmpty() ? m_id : reserva); }
    QString iconeNovoOuDoTema(const QString &nome) const;
    Q_INVOKABLE QString icone(const QString &nome) const;   // ícone colorido (de programa), no tamanho visível dos outros; vazio se não existe
    Q_INVOKABLE bool temIcone(const QString &nome) const;   // o ícone de app existe?
    // interface 5 (09/12): o desenho de dentro do ícone do programa, sem o disco branco (url de arquivo; vazia se não há)
    Q_INVOKABLE QString miolo() const;
    bool software() const;
    bool portatil() const;
    bool temDecoracaoNativa() const;
    bool vidroNasJanelas() const { return qgetenv("LAVYN_JANELA_VIDRO") == "1"; }   // 07/12: desligado de fábrica
    // só nos ensaios: a foto real do que a janela mostrou no último quadro
    Q_INVOKABLE bool foto(QQuickWindow *janela, const QString &arquivo) const;
    // o vidro desfocado atrás da janela (KWin), com os 4 cantos redondos; desligado sem o efeito ou com pouca memória
    Q_INVOKABLE void vidro(QQuickWindow *janela, bool ligado, int raio, int altura = 0) const;
    // a sombra da janela, desenhada pelo KWin em volta dela (fora da janela: sem margem transparente, os cliques e o
    // encaixe nas bordas continuam certos). Os mesmos valores da casca dos programas GTK (apps/casca.py, 02/12/2026);
    // maximizada: nenhuma
    Q_INVOKABLE void sombra(QQuickWindow *janela, bool ligada, bool foco, int raio) const;
    // a imagem da sombra em volta de uma janela de tamanho l×a (com folga de SOMBRA_FOLGA px em cada lado)
    static QImage desenharSombra(int l, int a, int raio, bool foco);
    static constexpr int SOMBRA_FOLGA = 40;
    Q_INVOKABLE QString ambiente(const QString &nome) const { return qEnvironmentVariable(nome.toUtf8().constData()); }
    // a apresentação da primeira vez (o mesmo apresentacao.json do 1.0: quem já viu no 1.0 não vê de novo)
    Q_INVOKABLE bool jaViu() const;
    Q_INVOKABLE void marcarVisto() const;
    // a ilustração do programa (usr/share/lavyn/ilustracoes), a escura no tema escuro; url vazia se não houver
    Q_INVOKABLE QString ilustracao(const QString &nome) const;
    // as 84 ilustrações 3D (16/12/2026) em /usr/lib/lavyn2/arte-3d: fundo "preto" ou "textura" = a folha de 30 quadros
    // (6 por linha, 240 px); "" = o desenho parado sem fundo (192 px). Vazio quando não existe
    Q_INVOKABLE QString arte84(const QString &nome, const QString &fundo = {}) const;
private:
    void atualizarMica();
    Tema *m_tema;
    QString m_id;
    QString m_micaUrl, m_micaDe;
};

class DesenhoSvg : public QQuickImageProvider {
public:
    DesenhoSvg() : QQuickImageProvider(QQuickImageProvider::Image, ForceAsynchronousImageLoading) {}
    QImage requestImage(const QString &id, QSize *tamanho, const QSize &pedido) override;
};

class Programa : public QObject {
    Q_OBJECT
    Q_CLASSINFO("D-Bus Interface", "org.lavyn.Programa")
public:
    // id = o do .desktop (org.lavyn.Relogio); nome = o que aparece na tela
    Programa(const QString &id, const QString &nome);
    // false: o programa já estava aberto e recebeu os argumentos (este processo pode sair)
    bool unico(const QStringList &args);
    // os arquivos da linha de comando com o caminho inteiro (o outro processo pode estar em outra pasta)
    static QStringList absolutos(const QStringList &args);
    // carrega <uri>/Main e entrega os argumentos de abertura
    bool carregar(const QString &uri, const QStringList &args);
    void medirQuadros();   // LAVYN_QUADROS=1: tempo até o primeiro quadro e intervalo entre quadros
    Tema tema;
    Ponte ponte;
    QQmlApplicationEngine motor;
public Q_SLOTS:
    Q_SCRIPTABLE void Abrir(const QStringList &args);
Q_SIGNALS:
    void pedido(const QStringList &args);
private:
    QString m_id;
    QString m_servico;
};
