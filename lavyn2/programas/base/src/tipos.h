// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Tema, Ponte e Programa como singletons COM TIPO no módulo de cada programa (docs/lavyn-2.0/tecnologias-08-12.md).
// Antes eram propriedades de contexto: o compilador do QML não sabia o tipo e as ligações não viravam C++.
// O nome no QML continua o mesmo (Tema.x, Ponte.y), então nenhum .qml muda.
#pragma once
#include "programa.h"
#include <QQmlEngine>
#include <QtQml/qqmlregistration.h>

// o programa aberto neste processo (um por processo); preenchido em Programa::carregar, antes do QML
inline Programa *g_programaAtual = nullptr;

// cada um devolve a instância que já existe em C++ (o moc não aceita macro própria aqui: escrito por extenso)
struct TemaQml {
    Q_GADGET
    QML_FOREIGN(Tema)
    QML_NAMED_ELEMENT(Tema)
    QML_SINGLETON
public:
    static Tema *create(QQmlEngine *, QJSEngine *)
    {
        Tema *o = &g_programaAtual->tema;
        QJSEngine::setObjectOwnership(o, QJSEngine::CppOwnership);
        return o;
    }
};
struct PonteQml {
    Q_GADGET
    QML_FOREIGN(Ponte)
    QML_NAMED_ELEMENT(Ponte)
    QML_SINGLETON
public:
    static Ponte *create(QQmlEngine *, QJSEngine *)
    {
        Ponte *o = &g_programaAtual->ponte;
        QJSEngine::setObjectOwnership(o, QJSEngine::CppOwnership);
        return o;
    }
};
struct ProgramaQml {
    Q_GADGET
    QML_FOREIGN(Programa)
    QML_NAMED_ELEMENT(Programa)
    QML_SINGLETON
public:
    static Programa *create(QQmlEngine *, QJSEngine *)
    {
        Programa *o = g_programaAtual;
        QJSEngine::setObjectOwnership(o, QJSEngine::CppOwnership);
        return o;
    }
};
