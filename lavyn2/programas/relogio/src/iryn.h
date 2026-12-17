// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// A Iryn no Relógio: as mesmas regras do 1.0 (relogio/iryn_rel.py), tudo neste PC.
//   "me acorda às 6h"   "alarme 7h30 dias úteis"   "timer de 10 minutos"   "desliga o PC em 1 hora"
//   "suspende o computador às 23h"   "abre o Melyn às 7h"   "me avisa de tomar remédio às 20h"
#pragma once
#include <QList>
#include <QPair>
#include <QString>
#include <QVariantMap>

// apps: (nome, id do .desktop) para "abre o X". Vazio se não entendeu; senão tipo, frase e o resto (como no 1.0)
QVariantMap irynEntender(const QString &texto, const QList<QPair<QString, QString>> &apps);
QString semAcento(const QString &t);
