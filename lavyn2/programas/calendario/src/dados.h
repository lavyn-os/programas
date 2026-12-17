// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// O que o Calendário guarda neste PC, nos MESMOS arquivos e formatos do 1.0:
//   ~/.config/lavyn/calendario.json                 {"uf": "AL"}  (o estado dos feriados)
//   ~/.local/share/lavyn/calendario/anotacoes.json  {"2026-12-02": "texto"}  (as anotações do dia)
// e as regras do 1.0 em C++ (feriados e a Iryn). Os eventos, as contas, os contatos, o tempo e os alertas vêm do motor
// do 1.0 pela ponte (calendario-ponte.py).
#pragma once
#include <QObject>
#include <QVariantList>
#include <QVariantMap>

class Dados : public QObject {
    Q_OBJECT
    Q_PROPERTY(QString uf READ uf WRITE setUf NOTIFY ufMudou)
    Q_PROPERTY(bool ufEscolhida READ ufEscolhida NOTIFY ufMudou)
    Q_PROPERTY(QVariantList estados READ estados CONSTANT)
    Q_PROPERTY(QVariantMap notas READ notas NOTIFY notasMudaram)
public:
    explicit Dados(QObject *pai = nullptr);
    QString uf() const { return m_uf.isEmpty() ? QStringLiteral("SP") : m_uf; }
    void setUf(const QString &uf);
    bool ufEscolhida() const { return !m_uf.isEmpty(); }
    QVariantList estados() const;                         // [{uf, nome}] por nome, como a lista do 1.0
    QVariantMap notas() const { return m_notas; }
    Q_INVOKABLE QString nomeDoEstado(const QString &uf) const;
    // primeira vez (sem "uf" no calendario.json): o estado da cidade do tempo, gravado como o 1.0 faz
    Q_INVOKABLE void escolherUfPelaCidade(const QString &nomeDaCidade);
    // {"AAAA-MM-DD": [{nome, tipo}]} de ini até fim (inclusive), no estado escolhido
    Q_INVOKABLE QVariantMap feriadosEntre(const QString &ini, const QString &fim) const;
    // [{data, nome, tipo}] do ano inteiro, por data
    Q_INVOKABLE QVariantList feriadosDoAno(int ano) const;
    Q_INVOKABLE void gravarNota(const QString &dia, const QString &texto);
    Q_INVOKABLE void lerNotas();
    // a Iryn: {titulo, inicio "AAAA-MM-DDTHH:MM:SS", diaTodo, frase} ou {} se não achou a data
    Q_INVOKABLE QVariantMap entender(const QString &texto) const;
Q_SIGNALS:
    void ufMudou();
    void notasMudaram();
private:
    void gravarCfg();
    QString m_uf;
    QVariantMap m_cfg;          // o calendario.json inteiro (o que o 1.0 ou outra versão gravou fica)
    QVariantMap m_notas;
};

// grava um objeto JSON como o json.dump(…, ensure_ascii=False, indent=1) do Python, por troca atômica
bool gravarJsonComoPython(const QString &arquivo, const QVariantMap &dados, bool atomico);
