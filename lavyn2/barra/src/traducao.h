// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
// A tradução do Lavyn 2.0 (criador, 03/12/2026: inglês, espanhol e chinês além do português). O texto em português é a
// própria chave: o qsTr("…") do QML procura a frase num arquivo JSON simples {"frase em português": "tradução"}, em
// LAVYN2_TRADUCOES (padrão /usr/share/lavyn2/traducoes)/<língua>.json. Sem arquivo, sem a frase ou em português, fica
// o texto de sempre. A língua vem de LAVYN2_LINGUA ou da do sistema (LANGUAGE, LC_ALL, LC_MESSAGES, LANG).
// Sem as ferramentas do Qt (lupdate/lrelease): nada a mais para instalar nem para compilar.
#include <QHash>
#include <QTranslator>

class Traducao : public QTranslator
{
public:
    static QString lingua(const QString &escolhida = {});          // "", "en", "es", "it" ou "zh_CN" ("" = português)
    static QString localidade();
    bool carregar(const QString &escolhida = {});
    bool isEmpty() const override { return m_frases.isEmpty(); }
    QString translate(const char *contexto, const char *fonte, const char *desambiguacao, int n) const override;

private:
    QHash<QString, QString> m_frases;
};

// liga a tradução no programa (uma vez, antes de carregar o QML)
void ligarTraducao(const QString &escolhida = {});
