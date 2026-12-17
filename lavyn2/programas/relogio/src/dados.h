// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Os dados do Relógio: o MESMO arquivo e a MESMA trava do 1.0 (relogio/dados.py), para o vigia do 1.0
// (lavyn-relogio-vigia.service) seguir disparando alarmes, timers e ações com o programa fechado.
#pragma once
#include <QFileSystemWatcher>
#include <QJsonObject>
#include <QProcess>
#include <QTimer>
#include <QVariantMap>
#include <functional>

class Dados : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantMap d READ d NOTIFY mudou)
    Q_PROPERTY(int tique READ tique NOTIFY tiqueMudou)                    // muda a cada segundo, só com a janela à vista
    Q_PROPERTY(bool vivo READ vivo WRITE setVivo NOTIFY vivoMudou)
    Q_PROPERTY(QStringList nomesCidades READ nomesCidades CONSTANT)
public:
    explicit Dados(QObject *pai = nullptr);
    QVariantMap d() const { return m_var; }
    int tique() const { return m_tique; }
    bool vivo() const { return m_relogio.isActive(); }
    void setVivo(bool v);
    QStringList nomesCidades() const;

    // textos (os mesmos do 1.0)
    Q_INVOKABLE QString diasTexto(const QVariantList &dias) const;
    Q_INVOKABLE QString fmtDur(double seg) const;
    Q_INVOKABLE QString horaAgora() const;
    Q_INVOKABLE QString dataDeHoje() const;
    Q_INVOKABLE QString proximoAlarme() const;
    Q_INVOKABLE QString textoAcao(const QVariantMap &a) const;
    Q_INVOKABLE QStringList resumo() const;
    Q_INVOKABLE QString horaEm(const QString &tz) const;
    Q_INVOKABLE QString diferenca(const QString &tz) const;
    // conversor de fuso: a hora na cidade se aqui fosse agora + desloc minutos (com "amanhã"/"ontem" quando muda o dia)
    Q_INVOKABLE QString horaEmDesloc(const QString &tz, int desloc) const;
    Q_INVOKABLE QString horaAquiDesloc(int desloc) const;
    // "Bom dia · 24° e sol" com a previsão guardada pelo Calendário (sem rede; vazio se não houver ou estiver velha)
    Q_INVOKABLE QString climaAgora() const;
    Q_INVOKABLE double agora() const;
    Q_INVOKABLE QString horaOk(const QString &t) const;
    Q_INVOKABLE QVariantList apps() const;

    // mudanças, sempre com a trava
    Q_INVOKABLE QString novoAlarme(const QString &hora, const QString &nome, const QVariantList &dias,
                                   const QString &som = {}, int soneca = 10);
    // troca hora, nome, dias, som e soneca de um alarme (vazio se a hora não vale; senão a hora)
    Q_INVOKABLE QString editarAlarme(const QString &id, const QString &hora, const QString &nome, const QVariantList &dias,
                                     const QString &som, int soneca);
    // os sons de alarme que existem neste PC: [{id, nome}] (id vazio = o som padrão do Lavyn)
    Q_INVOKABLE QVariantList sons() const;
    Q_INVOKABLE void ligar(const QString &lista, const QString &id, bool ativo);
    Q_INVOKABLE void apagar(const QString &lista, const QString &id);
    Q_INVOKABLE void novoTimer(const QString &nome, int seg);
    Q_INVOKABLE void renomearTimer(const QString &id, const QString &nome);
    Q_INVOKABLE void pausarTimer(const QString &id);
    Q_INVOKABLE void maisMinuto(const QString &id);
    Q_INVOKABLE void cronometro(const QString &o);                          // alternar, volta, zerar
    Q_INVOKABLE QString novaAcao(const QVariantMap &a);                    // vazio se a hora não vale; senão o texto
    Q_INVOKABLE void foco(bool comecar);
    Q_INVOKABLE void focoAjuste(const QString &chave, int v);
    Q_INVOKABLE bool sono(bool ativo, const QString &dormir, const QString &acordar);
    Q_INVOKABLE void addCidade(int i);
    Q_INVOKABLE void tirarCidade(const QString &nome);
    Q_INVOKABLE void fixarCidade(const QString &nome);
    Q_INVOKABLE QVariantMap alarme(const QString &id) const;
    // "Acordar o computador": liga/desliga no alarme; podeAcordar = a permissão (ferramentas/alarme-acordar-com-senha.sh)
    // está instalada. O próximo alarme com "acordar" programa o relógio da placa 1 minuto antes
    Q_INVOKABLE bool podeAcordar() const;
    Q_INVOKABLE void acordar(const QString &id, bool sim);
    Q_INVOKABLE void soneca(const QString &id);
    Q_INVOKABLE QVariantMap entender(const QString &texto) const;
    Q_INVOKABLE void fazer(const QVariantMap &r);

    // o som do alarme tocando, em laço até parar, começando baixo e subindo devagar; som = o id de sons()
    Q_INVOKABLE void tocar(bool sim, const QString &som = {});

Q_SIGNALS:
    void mudou();
    void tiqueMudou();
    void vivoMudou();

private:
    QJsonObject ler() const;
    void mudar(const std::function<void(QJsonObject &)> &f);
    void usar(const QJsonObject &d);
    void naoPerturbe(bool ligado);
    QJsonObject m_d;
    QVariantMap m_var;
    int m_tique = 0;
    QTimer m_relogio, m_olhar, m_laco;
    QFileSystemWatcher m_vigia;
    QProcess m_som;
    bool m_tocando = false;
    QString m_arqSom;
    double m_volume = 1.0;
    void tocarUmaVez();
    void agendarAcordar();
    qint64 m_acordarEm = -1;                                             // o que foi pedido ao ajudante por último
    mutable QVariantList m_apps;
};
