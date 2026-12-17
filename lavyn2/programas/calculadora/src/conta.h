// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// A Calculadora do Lavyn 2.0: as contas (sem eval: um leitor próprio, só números, operações e funções conhecidas),
// os números no jeito brasileiro (vírgula nos decimais, ponto nos milhares) e o histórico neste computador
// (~/.config/lavyn/calculadora.json).
#pragma once
#include <QObject>
#include <QVariantList>

class Conta : public QObject {
    Q_OBJECT
    Q_PROPERTY(QVariantList historico READ historico NOTIFY historicoMudou)
    Q_PROPERTY(bool graus READ graus WRITE setGraus NOTIFY ajustesMudaram)
    Q_PROPERTY(bool cientifica READ cientifica WRITE setCientifica NOTIFY ajustesMudaram)
public:
    explicit Conta(QObject *pai = nullptr);
    // {ok, valor (texto pronto), numero, erro}; a expressão é a da tela: 12,5 × (3 + 4)² ÷ 2 %
    Q_INVOKABLE QVariantMap calcular(const QString &expressao) const;
    Q_INVOKABLE QString formatar(double v) const;
    Q_INVOKABLE void guardar(const QString &expressao, const QString &valor);
    Q_INVOKABLE void limparHistorico();
    Q_INVOKABLE void copiar(const QString &texto) const;
    Q_INVOKABLE QString colado() const;            // o texto copiado, só com o que uma conta aceita
    // a fita (opção B, 08/12): grava o texto num .txt em Documentos; devolve o caminho ("" se não deu)
    Q_INVOKABLE QString salvarFita(const QString &texto) const;
    QVariantList historico() const { return m_hist; }
    bool graus() const { return m_graus; }
    bool cientifica() const { return m_cient; }
    void setGraus(bool v);
    void setCientifica(bool v);
Q_SIGNALS:
    void historicoMudou();
    void ajustesMudaram();
private:
    void gravar() const;
    QVariantList m_hist;
    bool m_graus = true, m_cient = false;
};
