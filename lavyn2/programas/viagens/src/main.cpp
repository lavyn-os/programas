// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Viagens do Lavyn 2.0 (programa novo): planejar viagens no próprio PC, sem servidor e sem compra nenhuma.
// Uso: lavyn2-viagens [--pagina inicio|roteiro|malas|documentos|orcamento]
// Ensaio: LAVYN_VIAGENS_PRINTS=pasta  fotografa as páginas e sai
#include "programa.h"
#include "viagens.h"
#include <QGuiApplication>
#include <QDir>
#include <QFile>
#include <cstdio>
#include <cstdlib>
#include <QQmlContext>

// ensaio de fotos: o programa usa uma casa própria em /tmp (configurações, dados e cache) e NUNCA grava nem apaga
// os dados de verdade (o roteiro de fotos favorita, cria, apaga e troca a cidade). A pasta some ao fechar.
static QString casaDeEnsaio(const char *variavel, const char *nome)
{
    if (qEnvironmentVariableIsEmpty(variavel)) return {};
    QByteArray molde = QByteArray("/tmp/lavyn-ensaio-") + nome + "-XXXXXX";
    if (!mkdtemp(molde.data())) { std::fprintf(stderr, "ensaio: sem pasta em /tmp\n"); std::exit(3); }
    const QString casa = QString::fromLocal8Bit(molde);
    for (const char *sub : {"config", "data", "cache", "state"}) QDir().mkpath(casa + '/' + sub);
    qputenv("XDG_CONFIG_HOME", (casa + "/config").toLocal8Bit());
    qputenv("XDG_DATA_HOME", (casa + "/data").toLocal8Bit());
    qputenv("XDG_CACHE_HOME", (casa + "/cache").toLocal8Bit());
    qputenv("XDG_STATE_HOME", (casa + "/state").toLocal8Bit());
    return casa;
}

int main(int argc, char **argv)
{
    const QString casaEnsaio = casaDeEnsaio("LAVYN_VIAGENS_PRINTS", "viagens");
    // a viagem de exemplo das fotos (Lisboa, com roteiro, malas, reservas e gastos), só na casa de ensaio
    if (!casaEnsaio.isEmpty()) {
        QDir().mkpath(casaEnsaio + "/data/lavyn/viagens");
        QFile f(casaEnsaio + "/data/lavyn/viagens/viagens.json");
        if (f.open(QIODevice::WriteOnly)) f.write(R"({"versao": 1, "viagens": [
 {"id": "v1", "destino": "Lisboa, Portugal", "inicio": "2027-03-11", "fim": "2027-03-16", "orcamento": 9000,
  "roteiro": [{"id": "r1", "dia": 1, "texto": "Chegada e check-in no hotel", "hora": "14:00"},
              {"id": "r2", "dia": 1, "texto": "Jantar no centro", "hora": "20:00"},
              {"id": "r3", "dia": 2, "texto": "Passeio pela Torre de Belém", "hora": "09:30"},
              {"id": "r4", "dia": 2, "texto": "Pastéis de Belém", "hora": ""},
              {"id": "r5", "dia": 3, "texto": "Sintra: Palácio da Pena", "hora": "10:00"}],
  "malas": [{"id": "m1", "texto": "Passaporte", "feito": true}, {"id": "m2", "texto": "Carregador do celular", "feito": true},
            {"id": "m3", "texto": "Adaptador de tomada", "feito": false}, {"id": "m4", "texto": "Remédios de uso diário", "feito": false},
            {"id": "m5", "texto": "Casaco leve", "feito": false}],
  "docs": [{"id": "d1", "tipo": "Voo", "titulo": "Voo GRU → LIS", "codigo": "XK7P2Q", "quando": "10/03/2027 22:15", "notas": ""},
           {"id": "d2", "tipo": "Hospedagem", "titulo": "Hotel na Baixa", "codigo": "88341", "quando": "11/03 a 16/03", "notas": "Café da manhã incluso"}],
  "gastos": [{"id": "g1", "valor": 4200, "descricao": "Passagens", "categoria": "Transporte"},
             {"id": "g2", "valor": 2350.5, "descricao": "Hotel", "categoria": "Hospedagem"},
             {"id": "g3", "valor": 180, "descricao": "Jantar", "categoria": "Alimentação"},
             {"id": "g4", "valor": 95, "descricao": "Ingressos Sintra", "categoria": "Passeios"}]},
 {"id": "v2", "destino": "Fernando de Noronha, PE", "inicio": "2027-07-02", "fim": "2027-07-08", "orcamento": 0,
  "roteiro": [], "malas": [], "docs": [], "gastos": []}]})");
    }
    QGuiApplication app(argc, argv);
    Viagens viagens;                                  // antes do Programa: o QML some primeiro ao fechar
    Programa p("org.lavyn.Viagens", "Viagens");
    p.ponte.reserva = "airplane-mode-symbolic";       // símbolo reserva no tema Lavyn2, se faltar o ícone do 2.0
    const QStringList args = app.arguments().mid(1);
    if (!p.unico(args)) return 0;
    p.motor.rootContext()->setContextProperty("Viagens", &viagens);
    if (!p.carregar("Lavyn.Viagens", args)) return 2;
    const int r = app.exec();
    if (!casaEnsaio.isEmpty()) QDir(casaEnsaio).removeRecursively();
    return r;
}
