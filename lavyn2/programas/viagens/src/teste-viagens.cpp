// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// As contas das Viagens (datas, dinheiro, totais) e o arquivo, numa pasta temporária. Sai 0 se tudo bate.
#include "viagens.h"
#include <QCoreApplication>
#include <QDate>
#include <QFile>
#include <QTemporaryDir>
#include <cstdio>

static int erros = 0;
#define CONFERE(c) do { if (!(c)) { std::fprintf(stderr, "falhou: %s (linha %d)\n", #c, __LINE__); ++erros; } } while (0)

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    QTemporaryDir dir;
    const QString arq = dir.path() + "/v/viagens.json";
    Viagens v(nullptr, arq);
    CONFERE(v.dataOk("12/01/2027") == "2027-01-12");
    CONFERE(v.dataOk("31/02/2027").isEmpty());
    CONFERE(v.valor("1.234,56") == 1234.56);
    CONFERE(v.valor("R$ 80") == 80);
    CONFERE(v.valor("1.500") == 1500);
    CONFERE(v.valor("abc") < 0);
    CONFERE(v.nova("", "12/01/2027", "13/01/2027").startsWith('!'));
    CONFERE(v.nova("Lisboa", "20/01/2027", "12/01/2027").startsWith('!'));
    const QDate h = QDate::currentDate();
    const QString id = v.nova("Lisboa, Portugal", h.addDays(10).toString("dd/MM/yyyy"), h.addDays(17).toString("dd/MM/yyyy"));
    CONFERE(!id.startsWith('!'));
    CONFERE(v.contagem(id)["numero"].toString() == "10");
    CONFERE(v.dias(id).size() == 8);
    CONFERE(v.adicionar(id, "gastos", {{"categoria", "Hospedagem"}, {"valor", "1.200,00"}, {"descricao", "Hotel"}}));
    CONFERE(v.adicionar(id, "gastos", {{"categoria", "Alimentação"}, {"valor", "300"}}));
    CONFERE(v.adicionar(id, "gastos", {{"categoria", "Hospedagem"}, {"valor", "100,50"}}));
    CONFERE(!v.adicionar(id, "gastos", {{"categoria", "Outros"}, {"valor", "-3"}}));
    CONFERE(v.gasto(id) == 1600.5);
    CONFERE(v.totais(id).first().toMap()["categoria"] == "Hospedagem");
    CONFERE(v.adicionar(id, "roteiro", {{"dia", 1}, {"texto", "Chegada"}, {"hora", "9:30"}}));
    CONFERE(!v.adicionar(id, "roteiro", {{"dia", 1}, {"texto", "x"}, {"hora", "25:00"}}));
    CONFERE(v.resumo(id).contains("• 09:30 Chegada") && v.resumo(id).startsWith("Viagem para Lisboa") && !v.resumo(id).contains("Hotel"));
    CONFERE(v.malasFeitas(id)["total"].toInt() == 6);
    const QString m = v.viagem(id)["malas"].toList().first().toMap()["id"].toString();
    v.marcar(id, m, true);
    CONFERE(v.malasFeitas(id)["feitas"].toInt() == 1);
    // relido do arquivo, igual
    Viagens w(nullptr, arq);
    CONFERE(w.gasto(id) == 1600.5 && w.malasFeitas(id)["feitas"].toInt() == 1);
    CONFERE(QFile(arq).permissions() == (QFileDevice::ReadOwner | QFileDevice::WriteOwner | QFileDevice::ReadUser | QFileDevice::WriteUser));
    w.apagar(id);
    CONFERE(w.lista().isEmpty());
    std::printf(erros ? "%d erro(s)\n" : "tudo certo\n", erros);
    return erros ? 1 : 0;
}
