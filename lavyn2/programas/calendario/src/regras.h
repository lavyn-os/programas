// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// As regras simples do Calendário, passadas do 1.0 para C++ sem mudar o resultado (conferidas por teste-regras.sh):
//   feriados (calendario/feriados.py): nacionais, os que dependem da Páscoa e os do estado; sem internet
//   a Iryn (calendario/iryn_cal.py): "marca dentista sexta às 15h", "reunião amanhã 9h30", "consulta 12/12 às 8h"
#pragma once
#include <QDate>
#include <QDateTime>
#include <QList>
#include <QMap>
#include <QPair>
#include <QString>
#include <QStringList>

namespace Feriados {
struct Feriado {
    QString nome;
    QString tipo;          // nacional, estadual ou facultativo
};
// as siglas na ordem do 1.0 (AC, AL, AP…) e o nome de cada estado
QStringList siglas();
QString nomeDoEstado(const QString &uf);
QDate pascoa(int ano);
// {dia: [(nome, tipo)]} na mesma ordem do 1.0
QMap<QDate, QList<Feriado>> doAno(int ano, const QString &uf);
QList<Feriado> noDia(const QDate &d, const QString &uf);
// o estado pela cidade do tempo (a mesma escolha do 1.0 na primeira vez); "SP" sem cidade
QString ufPadrao(const QString &nomeDaCidade);
}

namespace IrynCal {
struct Pedido {
    bool entendeu = false;
    QString titulo;
    QDateTime inicio;
    bool diaTodo = false;
    QString frase;
};
Pedido entender(const QString &texto, const QDate &hoje = QDate::currentDate());
QString semAcento(const QString &t);
}
