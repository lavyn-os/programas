// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Os dados das Viagens: um arquivo só, ~/.local/share/lavyn/viagens/viagens.json (só para a pessoa: 0600, porque
// guarda códigos de reserva). Nada vai para servidor nenhum; o clima é só LIDO da API aberta do open-meteo.
#pragma once
#include <QJsonArray>
#include <QJsonObject>
#include <QObject>
#include <QProcess>
#include <QVariantList>
#include <functional>

class Viagens : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList lista READ lista NOTIFY mudou)
    Q_PROPERTY(bool buscando READ buscando NOTIFY buscandoMudou)
    Q_PROPERTY(QStringList categorias READ categorias CONSTANT)
    Q_PROPERTY(QStringList tiposDoc READ tiposDoc CONSTANT)
public:
    explicit Viagens(QObject *pai = nullptr, const QString &arquivo = QString());
    QVariantList lista() const;
    bool buscando() const { return m_buscas > 0; }
    QStringList categorias() const;
    QStringList tiposDoc() const;
    QString arquivo() const { return m_arquivo; }

    Q_INVOKABLE QVariantMap viagem(const QString &id) const;
    Q_INVOKABLE QString dataOk(const QString &dma) const;               // "12/01/2027" → "2027-01-12" (vazio se não vale)
    Q_INVOKABLE QString dataCurta(const QString &iso) const;            // "12 de jan."
    Q_INVOKABLE QString periodo(const QString &id) const;               // "12 a 20 de jan. de 2027 · 9 dias"
    Q_INVOKABLE QVariantMap contagem(const QString &id) const;          // {numero, texto, fase: antes|durante|depois}
    Q_INVOKABLE QVariantList dias(const QString &id) const;             // [{n, iso, nome}]
    Q_INVOKABLE QVariantList totais(const QString &id) const;           // [{categoria, total, texto}] do maior ao menor
    Q_INVOKABLE double gasto(const QString &id) const;
    Q_INVOKABLE QString dinheiro(double v) const;                        // "R$ 1.234,56"
    Q_INVOKABLE double valor(const QString &t) const;                    // "1.234,56" → 1234.56 (-1 se não vale)
    Q_INVOKABLE QVariantMap clima(const QString &id) const;             // {titulo, dias: [{nome, max, min, texto, icone}]}
    Q_INVOKABLE QVariantMap malasFeitas(const QString &id) const;       // {feitas, total}
    // o texto para compartilhar: destino, datas e roteiro por dia (sem códigos de reserva nem gastos)
    Q_INVOKABLE QString resumo(const QString &id) const;

    // mudanças (cada uma grava na hora)
    Q_INVOKABLE QString nova(const QString &destino, const QString &inicio, const QString &fim);   // id ou erro "!texto"
    Q_INVOKABLE QString editar(const QString &id, const QString &destino, const QString &inicio, const QString &fim);
    Q_INVOKABLE void apagar(const QString &id);
    Q_INVOKABLE bool adicionar(const QString &id, const QString &lista, const QVariantMap &item);  // roteiro, malas, docs, gastos
    Q_INVOKABLE void tirar(const QString &id, const QString &lista, const QString &itemId);
    Q_INVOKABLE void marcar(const QString &id, const QString &itemId, bool feito);
    Q_INVOKABLE void desmarcarMalas(const QString &id);
    Q_INVOKABLE bool orcamento(const QString &id, const QString &texto);
    Q_INVOKABLE void buscarClima(const QString &id, bool forcar = false);   // geocoding + previsão (curl, só leitura)
    // o mapa do roteiro: cada atividade achada no Nominatim (OpenStreetMap, 1 pedido por segundo, cache local) vira um
    // ponto numerado sobre os ladrilhos do OpenStreetMap; a resposta chega em mapaPronto
    Q_INVOKABLE void montarMapa(const QString &id, int largura, int altura);

Q_SIGNALS:
    void mudou();
    void buscandoMudou();
    void climaFalhou(const QString &motivo);
    void mapaPronto(const QString &id, const QVariantMap &mapa);   // {ladrilhos: [{arquivo,x,y}], pontos: [{n,x,y,texto}]}

private:
    void ler();
    bool gravar();
    void mudar(const QString &id, const std::function<void(QJsonObject &)> &f);
    int achar(const QString &id) const;
    void curl(const QString &url, const std::function<void(const QJsonObject &)> &pronto);
    void geocodificar(const QStringList &pedidos, int i, const std::function<void()> &fim);
    void baixarLadrilhos(const QStringList &faltam, int i, const std::function<void()> &fim);
    QJsonObject m_geo;                 // cache: "texto, destino" → [lat, lon] (ou null quando não achou)
    bool m_geoLido = false;
    bool m_montando = false;
    QString m_arquivo;
    QJsonArray m_v;
    int m_buscas = 0;
};
