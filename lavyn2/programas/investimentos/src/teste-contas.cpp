// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// As contas dos simuladores do Investimentos (IR regressivo, poupança, juros compostos, leitura de números).
#include "dados.h"
#include <QCoreApplication>
#include <cmath>
#include <cstdio>

static int falhas = 0;
static void conferir(bool ok, const char *o)
{
    if (!ok) { std::printf("FALHOU: %s\n", o); ++falhas; }
}
static bool perto(double a, double b, double tol = 0.01) { return std::fabs(a - b) <= tol; }

int main(int argc, char **argv)
{
    QCoreApplication app(argc, argv);
    conferir(Contas::aliquotaIR(180) == 0.225, "IR até 180 dias");
    conferir(Contas::aliquotaIR(181) == 0.20, "IR 181 dias");
    conferir(Contas::aliquotaIR(720) == 0.175, "IR 720 dias");
    conferir(Contas::aliquotaIR(721) == 0.15, "IR acima de 720 dias");
    conferir(perto(Contas::poupancaAnual(13.75), 6.1678, 0.001), "poupança com Selic alta");
    conferir(perto(Contas::poupancaAnual(8.0), 5.6), "poupança com Selic baixa");
    conferir(perto(Contas::mensal(12.6825), 0.01, 0.00001), "taxa ao mês");
    const auto s = Contas::serie(1000, 100, 0, 12);
    conferir(s.size() == 13 && perto(s.last(), 2200), "série sem juros");
    const auto j = Contas::serie(1000, 0, 12.6825, 12);
    conferir(perto(j.last(), 1126.83), "juros compostos de 1 % ao mês");
    conferir(perto(Contas::numero("1.234,56"), 1234.56), "número brasileiro");
    conferir(perto(Contas::numero("R$ 1234.5"), 1234.5), "número com ponto");
    conferir(Contas::numero("abc") == 0.0, "texto inválido");
    conferir(Contas::dinheiro(1234.5) == QStringLiteral("R$ 1.234,50"), "dinheiro");
    conferir(Contas::numero("200,00abc") == 0.0 && !Contas::erro("200,00abc", Contas::MAXIMO_VALOR).isEmpty(), "número com letras");
    conferir(Contas::numero("1e400") == 0.0 && !Contas::erro("1e400", Contas::MAXIMO_VALOR).isEmpty(), "número gigante");
    conferir(Contas::numero("99999999999999999") == 0.0, "mais de 16 dígitos");
    conferir(!Contas::erro("-5", Contas::MAXIMO_VALOR).isEmpty(), "negativo tem aviso");
    conferir(Contas::erro("1.500,00", Contas::MAXIMO_VALOR).isEmpty(), "valor bom sem aviso");
    conferir(Contas::dinheiro(std::nan("")) == QStringLiteral("—"), "nan não vira texto");
    std::printf(falhas ? "%d falha(s)\n" : "tudo certo\n", falhas);
    return falhas ? 1 : 0;
}
