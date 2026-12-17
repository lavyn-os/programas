// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Dados e Previsao do Relógio como singletons com tipo (como Tema e Ponte em base/src/tipos.h); o QML não muda.
#pragma once
#include "dados.h"
#include "motorpy.h"
#include <QQmlEngine>
#include <QtQml/qqmlregistration.h>

inline Dados *g_dadosRelogio = nullptr;
inline MotorPy *g_previsaoRelogio = nullptr;

struct DadosQml {
    Q_GADGET
    QML_FOREIGN(Dados)
    QML_NAMED_ELEMENT(Dados)
    QML_SINGLETON
public:
    static Dados *create(QQmlEngine *, QJSEngine *)
    {
        QJSEngine::setObjectOwnership(g_dadosRelogio, QJSEngine::CppOwnership);
        return g_dadosRelogio;
    }
};
struct PrevisaoQml {
    Q_GADGET
    QML_FOREIGN(MotorPy)
    QML_NAMED_ELEMENT(Previsao)
    QML_SINGLETON
public:
    static MotorPy *create(QQmlEngine *, QJSEngine *)
    {
        QJSEngine::setObjectOwnership(g_previsaoRelogio, QJSEngine::CppOwnership);
        return g_previsaoRelogio;
    }
};
