// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include <QCoreApplication>
#include "motorpy.h"
#include <QJsonDocument>
#include <QJsonObject>
#include <QProcess>

MotorPy::MotorPy(const QString &ponte, const char *variavel, QObject *pai)
    : QObject(pai), m_ponte(qEnvironmentVariable(variavel, ponte))
{
    // nos ensaios (LAVYN2_PROGRAMAS = a pasta lavyn2/programas do projeto) a ponte vem de lá, sem variável própria
    const QString prog = qEnvironmentVariable("LAVYN2_PROGRAMAS");
    if (!qEnvironmentVariableIsSet(variavel) && !prog.isEmpty() && ponte.startsWith("/usr/lib/lavyn2/"))
        m_ponte = prog + '/' + ponte.mid(16);
}

// os textos em português que o motor em Python manda para a tela (erro, aviso, título…) passam pela mesma tradução
// do QML: só os valores dessas chaves, só a frase exata (lavyn2/ferramentas/traducao-cobertura.py junta as frases)
static QVariant traduzir(const QVariant &v, const QString &chave = {})
{
    static const QStringList visiveis = {"erro", "aviso", "texto", "titulo", "sub", "detalhe", "mensagem", "rotulo", "dica"};
    if (v.typeId() == QMetaType::QVariantMap) {
        QVariantMap m = v.toMap();
        for (auto i = m.begin(); i != m.end(); ++i) i.value() = traduzir(i.value(), i.key());
        return m;
    }
    if (v.typeId() == QMetaType::QVariantList) {
        QVariantList l = v.toList();
        for (QVariant &x : l) x = traduzir(x, chave);
        return l;
    }
    if (v.typeId() == QMetaType::QString && visiveis.contains(chave))
        return QCoreApplication::translate("Lavyn", v.toString().toUtf8().constData());
    return v;
}

void MotorPy::pedir(const QString &comando, const QVariantMap &args, const QJSValue &fn)
{
    const Pedido p{comando, args, fn};
    if (fila && m_ocupado) { m_espera.enqueue(p); return; }
    rodar(p);
}

void MotorPy::proximo()
{
    m_ocupado = false;
    if (fila && !m_espera.isEmpty()) rodar(m_espera.dequeue());
}

void MotorPy::rodar(const Pedido &pedido)
{
    m_ocupado = true;
    const QJSValue fn = pedido.fn;
    auto responder = [this, fn](const QVariantMap &r) {
        QJSValue f = fn;
        if (f.isCallable() && motor) f.call({motor->toScriptValue(r)});
        proximo();
    };
    // modo foto: os comandos listados em LAVYN2_ENSAIO_SEM_GRAVAR (ex.: "criar,apagar,editar") nunca chegam à ponte,
    // seja qual for a versão instalada; assim um roteiro de fotos não grava nada nos dados reais (agenda, contas…)
    static const QStringList semGravar = qEnvironmentVariable("LAVYN2_ENSAIO_SEM_GRAVAR").split(',', Qt::SkipEmptyParts);
    if (semGravar.contains(pedido.comando)) {
        QMetaObject::invokeMethod(this, [responder] { responder({{"ok", true}, {"ensaio", true}}); }, Qt::QueuedConnection);
        return;
    }
    auto *p = new QProcess(this);
    connect(p, &QProcess::finished, this, [p, responder](int codigo) {
        p->deleteLater();
        QJsonObject r = QJsonDocument::fromJson(p->readAllStandardOutput()).object();
        if (r.isEmpty() && codigo) r["erro"] = QCoreApplication::translate("Lavyn", "O motor deste programa não respondeu.");
        responder(traduzir(r.toVariantMap()).toMap());
    });
    connect(p, &QProcess::errorOccurred, this, [p, responder](QProcess::ProcessError e) {
        if (e != QProcess::FailedToStart) return;
        p->deleteLater();
        responder({{"erro", QCoreApplication::translate("Lavyn", "Não achei o Python deste computador.")}});
    });
    p->start("python3", {"-I", m_ponte, pedido.comando});
    p->write(QJsonDocument(QJsonObject::fromVariantMap(pedido.args)).toJson(QJsonDocument::Compact));
    p->closeWriteChannel();
}
