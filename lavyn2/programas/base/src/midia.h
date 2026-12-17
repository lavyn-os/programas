// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Som e câmera dos programas, pelo GStreamer (o mesmo do 1.0, bloco/midia.py): tocar um áudio, gravar do microfone
// em Opus e mostrar a câmera e tirar a foto. O microfone e a câmera só ligam enquanto a pessoa está usando.
#pragma once
#include <QImage>
#include <QQuickPaintedItem>
#include <QTimer>
#include <QUrl>

void registrarMidia();         // Lavyn.Midia: Tocador, Gravador, Camera
bool temCamera();

class Tocador : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString arquivo MEMBER m_arquivo NOTIFY arquivoMudou)
    Q_PROPERTY(bool tocando READ tocando NOTIFY mudou)
    Q_PROPERTY(double posicao READ posicao NOTIFY mudou)       // segundos
    Q_PROPERTY(double duracao READ duracao NOTIFY mudou)
public:
    explicit Tocador(QObject *pai = nullptr);
    ~Tocador() override;
    Q_INVOKABLE void alternar();
    Q_INVOKABLE void ir(double seg);
    Q_INVOKABLE void parar();
    bool tocando() const { return m_tocando; }
    double posicao() const { return m_pos; }
    double duracao() const { return m_dur; }
Q_SIGNALS:
    void arquivoMudou();
    void mudou();
private:
    void olhar();
    void *m_play = nullptr;
    QString m_arquivo;
    bool m_tocando = false, m_fim = false;
    double m_pos = 0, m_dur = 0;
    QTimer m_relogio;
};

class Gravador : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool gravando READ gravando NOTIFY gravandoMudou)
    Q_PROPERTY(double segundos READ segundos NOTIFY tique)
    Q_PROPERTY(QVariantList niveis READ niveis NOTIFY tique)     // os últimos 9 volumes (0..1), para as ondinhas
public:
    explicit Gravador(QObject *pai = nullptr);
    ~Gravador() override { cancelar(); }
    Q_INVOKABLE bool comecar(const QString &arquivo);
    Q_INVOKABLE void parar();                 // termina o arquivo direitinho; depois emite pronto(arquivo, ok)
    Q_INVOKABLE void cancelar();
    bool gravando() const { return m_pipe; }
    double segundos() const;
    QVariantList niveis() const { return m_niveis; }
Q_SIGNALS:
    void gravandoMudou();
    void tique();
    void pronto(const QString &arquivo, bool ok, double segundos);
private:
    void olhar();
    void encerrar();
    void *m_pipe = nullptr;
    QString m_arquivo;
    qint64 m_inicio = 0;
    bool m_parando = false;
    QVariantList m_niveis;
    QTimer m_relogio, m_limite;
};

class Camera : public QQuickPaintedItem {
    Q_OBJECT
    Q_PROPERTY(bool ligada READ ligada NOTIFY ligadaMudou)
public:
    explicit Camera(QQuickItem *pai = nullptr);
    ~Camera() override { desligar(); }
    Q_INVOKABLE bool ligar();
    Q_INVOKABLE void desligar();
    Q_INVOKABLE bool foto(const QString &arquivo);
    bool ligada() const { return m_pipe; }
    void paint(QPainter *p) override;
Q_SIGNALS:
    void ligadaMudou();
private:
    QImage puxar(uint64_t espera);
    void *m_pipe = nullptr, *m_sink = nullptr;
    QImage m_quadro;
    QTimer m_relogio;
};
