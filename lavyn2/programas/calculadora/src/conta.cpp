// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include "conta.h"
#include <QClipboard>
#include <QDateTime>
#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QJsonArray>
#include <QJsonDocument>
#include <QJsonObject>
#include <QSaveFile>
#include <QStandardPaths>
#include <algorithm>
#include <cmath>
#include <stdexcept>

static QString arquivo()
{
    const QString x = qEnvironmentVariable("XDG_CONFIG_HOME");
    return (x.isEmpty() ? QDir::homePath() + "/.config" : x) + "/lavyn/calculadora.json";
}

namespace {
struct Erro : std::runtime_error { using std::runtime_error::runtime_error; };

// o leitor: soma → produto → potência → unário → fator (com % e ! depois); multiplicação sem sinal: 2π, 3(4+1)
class Leitor {
public:
    Leitor(const QString &t, bool graus) : s(t), g(graus) {}
    double tudo()
    {
        const double v = soma();
        pular();
        if (i < s.size()) throw Erro("Conta incompleta");
        return v;
    }
private:
    QString s; int i = 0; bool g;
    void pular() { while (i < s.size() && s[i].isSpace()) ++i; }
    bool ve(QChar c) { pular(); if (i < s.size() && s[i] == c) { ++i; return true; } return false; }
    bool palavra(const QString &p) { pular(); if (s.mid(i, p.size()) == p) { i += p.size(); return true; } return false; }
    double soma()
    {
        double v = produto();
        for (;;) {
            if (ve('+')) v += produtoComPorcento(v);
            else if (ve('-') || ve(QChar(0x2212))) v -= produtoComPorcento(v);
            else return v;
        }
    }
    // 200 + 10% = 220 (o jeito de toda calculadora de bolso)
    double produtoComPorcento(double base) { return produto(&base); }
    double produto(const double *base = nullptr)
    {
        double v = potencia(base);
        for (;;) {
            if (ve('*') || ve(QChar(0x00D7))) v *= potencia(nullptr);
            else if (ve('/') || ve(QChar(0x00F7))) {
                const double d = potencia(nullptr);
                if (d == 0) throw Erro("Não dá para dividir por zero");
                v /= d;
            } else {
                pular();
                // multiplicação sem sinal: 2π, 2(3), (2)(3), 2√9
                if (i < s.size() && (s[i] == '(' || s[i] == QChar(0x03C0) || s[i] == QChar(0x221A) || s[i].isLetter()))
                    v *= potencia(nullptr);
                else return v;
            }
        }
    }
    double potencia(const double *base)
    {
        double v = unario(base);
        if (ve('^')) {
            const double e = potencia(nullptr);                        // à direita: 2^3^2 = 2^9
            v = std::pow(v, e);
        } else if (ve(QChar(0x00B2))) v = v * v;
        else if (ve(QChar(0x00B3))) v = v * v * v;
        return v;
    }
    double unario(const double *base)
    {
        if (ve('-') || ve(QChar(0x2212))) return -unario(base);
        if (ve('+')) return unario(base);
        return posfixo(base);
    }
    double posfixo(const double *base)
    {
        double v = fator();
        for (;;) {
            if (ve('%')) v = base ? *base * v / 100 : v / 100;
            else if (ve('!')) {
                if (v < 0 || v != std::floor(v) || v > 170) throw Erro("Fatorial só de 0 a 170, inteiro");
                double f = 1;
                for (int k = 2; k <= int(v); ++k) f *= k;
                v = f;
            } else if (ve(QChar(0x00B2))) v = v * v;
            else return v;
        }
    }
    double angulo(double v) const { return g ? v * M_PI / 180 : v; }
    double fator()
    {
        pular();
        if (ve('(')) {
            const double v = soma();
            if (!ve(')') && i < s.size()) throw Erro("Falta fechar o parêntese");
            return v;
        }
        if (ve(QChar(0x03C0)) || palavra("pi")) return M_PI;
        if (ve(QChar(0x221A))) return raiz(fator());
        struct F { const char *n; int t; };
        static const F funcoes[] = {{"sen", 0}, {"sin", 0}, {"cos", 1}, {"tan", 2}, {"ln", 3}, {"log", 4}, {"raiz", 5}, {"sqrt", 5}};
        for (const F &f : funcoes)
            if (palavra(QString::fromLatin1(f.n))) {
                const double x = fator();
                switch (f.t) {
                case 0: return limpar(std::sin(angulo(x)));
                case 1: return limpar(std::cos(angulo(x)));
                case 2: {
                    const double c = std::cos(angulo(x));
                    if (std::abs(c) < 1e-12) throw Erro("Tangente sem valor nesse ângulo");
                    return limpar(std::tan(angulo(x)));
                }
                case 3: if (x <= 0) throw Erro("Logaritmo só de número positivo"); return std::log(x);
                case 4: if (x <= 0) throw Erro("Logaritmo só de número positivo"); return std::log10(x);
                default: return raiz(x);
                }
            }
        if (palavra("e") && !(i < s.size() && s[i].isLetter())) return M_E;
        // número: 1.234,56 (o ponto separa milhares e a vírgula os decimais)
        const int ini = i;
        QString n;
        while (i < s.size() && (s[i].isDigit() || s[i] == ',' || s[i] == '.')) {
            if (s[i] == ',') n += '.';
            else if (s[i] != '.') n += s[i];
            ++i;
        }
        if (n.isEmpty() || n == ".") { i = ini; throw Erro(i < s.size() ? "Conta inválida" : "Conta incompleta"); }
        bool ok = false;
        const double v = n.toDouble(&ok);
        if (!ok) throw Erro("Número inválido");
        return v;
    }
    static double raiz(double x) { if (x < 0) throw Erro("Raiz de número negativo não existe aqui"); return std::sqrt(x); }
    static double limpar(double v) { return std::abs(v) < 1e-12 ? 0 : v; }       // sen(180°) = 0, não 1,2e-16
};
}

Conta::Conta(QObject *pai) : QObject(pai)
{
    QFile f(arquivo());
    if (f.open(QIODevice::ReadOnly)) {
        const QJsonObject o = QJsonDocument::fromJson(f.readAll()).object();
        m_hist = o["historico"].toArray().toVariantList();
        m_graus = o.value("graus").toBool(true);
        m_cient = o.value("cientifica").toBool(false);
    }
}

void Conta::gravar() const
{
    QDir().mkpath(QFileInfo(arquivo()).absolutePath());
    QSaveFile f(arquivo());
    if (!f.open(QIODevice::WriteOnly)) return;
    f.write(QJsonDocument(QJsonObject{{"historico", QJsonArray::fromVariantList(m_hist)}, {"graus", m_graus},
                                      {"cientifica", m_cient}}).toJson());
    f.commit();
}

void Conta::setGraus(bool v) { if (v != m_graus) { m_graus = v; gravar(); Q_EMIT ajustesMudaram(); } }
void Conta::setCientifica(bool v) { if (v != m_cient) { m_cient = v; gravar(); Q_EMIT ajustesMudaram(); } }

QString Conta::formatar(double v) const
{
    if (std::isnan(v)) return "Erro";
    if (std::isinf(v)) return v > 0 ? "∞" : "−∞";
    if (v != 0 && (std::abs(v) >= 1e15 || std::abs(v) < 1e-9)) {        // muito grande ou muito pequeno: 1,5 × 10¹⁸
        QString t = QString::number(v, 'e', 9);
        const int e = t.indexOf('e');
        QString m = t.left(e);
        while (m.contains('.') && (m.endsWith('0') || m.endsWith('.'))) m.chop(1);
        static const QString sobe = QStringLiteral("⁰¹²³⁴⁵⁶⁷⁸⁹");
        QString ex;
        for (const QChar c : QString::number(t.mid(e + 1).toInt())) ex += c == '-' ? QStringLiteral("⁻") : QString(sobe[c.digitValue()]);
        return m.replace('.', ',').replace('-', QChar(0x2212)) + " × 10" + ex;
    }
    // no máximo 12 algarismos significativos (o resto é a sobra da conta em binário)
    const int casas = v == 0 ? 0 : std::clamp(11 - int(std::floor(std::log10(std::abs(v)))), 0, 20);
    QString t = QString::number(v, 'f', casas);
    while (t.contains('.') && (t.endsWith('0') || t.endsWith('.'))) t.chop(1);
    const bool neg = t.startsWith('-');
    if (neg) t = t.mid(1);
    QString inteiro = t.section('.', 0, 0), dec = t.section('.', 1);
    for (int k = inteiro.size() - 3; k > 0; k -= 3) inteiro.insert(k, '.');
    return (neg ? QStringLiteral("−") : QString()) + inteiro + (dec.isEmpty() ? QString() : ',' + dec);
}

QVariantMap Conta::calcular(const QString &expressao) const
{
    QString e = expressao.trimmed();
    if (e.isEmpty()) return {{"ok", false}, {"erro", ""}};
    // parênteses que faltam fechar: fecha sozinho (como toda calculadora)
    const int falta = e.count('(') - e.count(')');
    for (int k = 0; k < falta; ++k) e += ')';
    try {
        const double v = Leitor(e, m_graus).tudo();
        if (std::isnan(v)) return {{"ok", false}, {"erro", "Conta sem resultado"}};
        if (std::isinf(v)) return {{"ok", false}, {"erro", "Número grande demais"}};
        return {{"ok", true}, {"numero", v}, {"valor", formatar(v)}};
    } catch (const Erro &x) {
        return {{"ok", false}, {"erro", QString::fromUtf8(x.what())}};
    }
}

void Conta::guardar(const QString &expressao, const QString &valor)
{
    if (!m_hist.isEmpty() && m_hist.first().toMap()["conta"] == expressao) return;
    m_hist.prepend(QVariantMap{{"conta", expressao}, {"valor", valor}, {"quando", QDateTime::currentSecsSinceEpoch()}});
    while (m_hist.size() > 100) m_hist.removeLast();
    gravar();
    Q_EMIT historicoMudou();
}

void Conta::limparHistorico() { m_hist.clear(); gravar(); Q_EMIT historicoMudou(); }

void Conta::copiar(const QString &texto) const { QGuiApplication::clipboard()->setText(texto); }

QString Conta::colado() const
{
    QString r;
    for (const QChar c : QGuiApplication::clipboard()->text().left(200)) {
        if (c.isDigit() || QStringLiteral("+−×÷^%!(),.πe²√").contains(c)) r += c;
        else if (c == '-') r += QChar(0x2212);
        else if (c == '*') r += QChar(0x00D7);
        else if (c == '/') r += QChar(0x00F7);
    }
    return r;
}

QString Conta::salvarFita(const QString &texto) const
{
    QString pasta = QStandardPaths::writableLocation(QStandardPaths::DocumentsLocation);
    if (pasta.isEmpty()) pasta = QDir::homePath();
    QDir().mkpath(pasta);
    const QString nome = QStringLiteral("Fita da calculadora %1.txt")
                             .arg(QDateTime::currentDateTime().toString(QStringLiteral("yyyy-MM-dd HH'h'mm'm'ss")));
    QSaveFile f(QDir(pasta).filePath(nome));
    if (!f.open(QIODevice::WriteOnly)) return {};
    f.write(texto.toUtf8());
    return f.commit() ? f.fileName() : QString();
}
