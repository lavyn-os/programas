// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#include <QCoreApplication>
#include "regras.h"
#include <QRegularExpression>

// ───────── feriados (as mesmas tabelas de feriados.py; Lei 662/1949 e alterações e as leis de cada estado) ─────────
namespace {
struct Fixo {
    int mes, dia;
    const char *nome;
};
const QList<Fixo> NACIONAIS{{1, 1, "Confraternização Universal"}, {4, 21, "Tiradentes"}, {5, 1, "Dia do Trabalho"},
                            {9, 7, "Independência do Brasil"}, {10, 12, "Nossa Senhora Aparecida"}, {11, 2, "Finados"},
                            {11, 15, "Proclamação da República"}, {11, 20, "Dia da Consciência Negra"}, {12, 25, "Natal"}};
struct Estado {
    const char *uf, *nome;
    QList<Fixo> feriados;
};
// na ordem do 1.0 (a escolha pela cidade segue esta ordem)
const QList<Estado> ESTADOS{
    {"AC", "Acre", {{1, 23, "Dia do Evangélico"}, {6, 15, "Aniversário do Acre"}, {8, 6, "Revolução Acreana"},
                    {9, 5, "Dia da Amazônia"}, {11, 17, "Tratado de Petrópolis"}}},
    {"AL", "Alagoas", {{6, 24, "São João"}, {6, 29, "São Pedro"}, {9, 16, "Emancipação Política de Alagoas"},
                       {11, 30, "Dia do Evangélico"}}},
    {"AP", "Amapá", {{3, 19, "São José"}, {9, 13, "Criação do Território do Amapá"}}},
    {"AM", "Amazonas", {{9, 5, "Elevação do Amazonas a Província"}, {12, 8, "Nossa Senhora da Conceição"}}},
    {"BA", "Bahia", {{7, 2, "Independência da Bahia"}}},
    {"CE", "Ceará", {{3, 19, "São José"}, {3, 25, "Data Magna do Ceará"}}},
    {"DF", "Distrito Federal", {{11, 30, "Dia do Evangélico"}}},
    {"ES", "Espírito Santo", {}},
    {"GO", "Goiás", {}},
    {"MA", "Maranhão", {{7, 28, "Adesão do Maranhão à Independência"}}},
    {"MT", "Mato Grosso", {}},
    {"MS", "Mato Grosso do Sul", {{10, 11, "Criação do Estado"}}},
    {"MG", "Minas Gerais", {}},
    {"PA", "Pará", {{8, 15, "Adesão do Pará à Independência"}}},
    {"PB", "Paraíba", {{8, 5, "Fundação do Estado"}}},
    {"PR", "Paraná", {{12, 19, "Emancipação do Paraná"}}},
    {"PE", "Pernambuco", {{3, 6, "Revolução Pernambucana"}}},
    {"PI", "Piauí", {{3, 13, "Batalha do Jenipapo"}, {10, 19, "Dia do Piauí"}}},
    {"RJ", "Rio de Janeiro", {{4, 23, "São Jorge"}}},
    {"RN", "Rio Grande do Norte", {{10, 3, "Mártires de Cunhaú e Uruaçu"}}},
    {"RS", "Rio Grande do Sul", {{9, 20, "Revolução Farroupilha"}}},
    {"RO", "Rondônia", {{1, 4, "Criação do Estado"}, {6, 18, "Dia do Evangélico"}}},
    {"RR", "Roraima", {{10, 5, "Criação de Roraima"}}},
    {"SC", "Santa Catarina", {{8, 11, "Data Magna de Santa Catarina"}}},
    {"SP", "São Paulo", {{7, 9, "Revolução Constitucionalista"}}},
    {"SE", "Sergipe", {{7, 8, "Emancipação de Sergipe"}}},
    {"TO", "Tocantins", {{3, 18, "Autonomia do Tocantins"}, {9, 8, "Nossa Senhora da Natividade"}, {10, 5, "Criação do Tocantins"}}},
};
// o estado das cidades mais comuns, para escolher sozinho na primeira vez (na ordem do 1.0)
const QList<QPair<const char *, const char *>> POR_CIDADE{
    {"Maceió", "AL"}, {"Arapiraca", "AL"}, {"Recife", "PE"}, {"Salvador", "BA"}, {"Fortaleza", "CE"}, {"Natal", "RN"},
    {"João Pessoa", "PB"}, {"Aracaju", "SE"}, {"Teresina", "PI"}, {"São Luís", "MA"}, {"Belém", "PA"}, {"Manaus", "AM"},
    {"Macapá", "AP"}, {"Boa Vista", "RR"}, {"Porto Velho", "RO"}, {"Rio Branco", "AC"}, {"Palmas", "TO"},
    {"Brasília", "DF"}, {"Goiânia", "GO"}, {"Cuiabá", "MT"}, {"Campo Grande", "MS"}, {"Belo Horizonte", "MG"},
    {"Vitória", "ES"}, {"Rio de Janeiro", "RJ"}, {"São Paulo", "SP"}, {"Curitiba", "PR"}, {"Florianópolis", "SC"},
    {"Porto Alegre", "RS"}};

const Estado *estado(const QString &uf)
{
    for (const Estado &e : ESTADOS)
        if (uf == QLatin1String(e.uf)) return &e;
    return nullptr;
}
}

QStringList Feriados::siglas()
{
    QStringList r;
    for (const Estado &e : ESTADOS) r << QString::fromLatin1(e.uf);
    return r;
}

QString Feriados::nomeDoEstado(const QString &uf)
{
    const Estado *e = estado(uf);
    return e ? QString::fromUtf8(e->nome) : QString();
}

QDate Feriados::pascoa(int ano)
{
    // algoritmo de Meeus/Jones/Butcher (o mesmo do 1.0)
    const int a = ano % 19, b = ano / 100, c = ano % 100;
    const int d = b / 4, e = b % 4;
    const int f = (b + 8) / 25;
    const int g = (b - f + 1) / 3;
    const int h = (19 * a + b - d - g + 15) % 30;
    const int i = c / 4, k = c % 4;
    const int l = (32 + 2 * e + 2 * i - h - k) % 7;
    const int m = (a + 11 * h + 22 * l) / 451;
    return QDate(ano, (h + l - 7 * m + 114) / 31, ((h + l - 7 * m + 114) % 31) + 1);
}

QMap<QDate, QList<Feriados::Feriado>> Feriados::doAno(int ano, const QString &uf)
{
    QMap<QDate, QList<Feriado>> r;
    auto por = [&r](const QDate &d, const QString &nome, const char *tipo) { r[d].append({nome, QString::fromLatin1(tipo)}); };
    for (const Fixo &x : NACIONAIS) por(QDate(ano, x.mes, x.dia), QString::fromUtf8(x.nome), "nacional");
    const QDate p = pascoa(ano);
    por(p.addDays(-48), QStringLiteral("Carnaval"), "facultativo");
    por(p.addDays(-47), QStringLiteral("Carnaval"), "facultativo");
    por(p.addDays(-2), QStringLiteral("Sexta-feira Santa"), "nacional");
    por(p, QStringLiteral("Páscoa"), "facultativo");
    por(p.addDays(60), QStringLiteral("Corpus Christi"), "facultativo");
    if (const Estado *e = estado(uf))
        for (const Fixo &x : e->feriados) por(QDate(ano, x.mes, x.dia), QString::fromUtf8(x.nome), "estadual");
    return r;
}

QList<Feriados::Feriado> Feriados::noDia(const QDate &d, const QString &uf)
{
    return doAno(d.year(), uf).value(d);
}

QString Feriados::ufPadrao(const QString &nome)
{
    if (nome.isEmpty()) return QStringLiteral("SP");
    for (const auto &[cid, uf] : POR_CIDADE)
        if (nome.startsWith(QString::fromUtf8(cid))) return QString::fromLatin1(uf);
    for (const Estado &e : ESTADOS)
        if (nome.contains(QString::fromUtf8(e.nome))) return QString::fromLatin1(e.uf);
    return QStringLiteral("SP");
}

// ───────── a Iryn (as mesmas regras de iryn_cal.py) ─────────
namespace {
const QStringList DIAS{"segunda", "terca", "quarta", "quinta", "sexta", "sabado", "domingo"};
const QStringList MESES{"janeiro", "fevereiro", "marco", "abril", "maio", "junho", "julho", "agosto", "setembro", "outubro",
                        "novembro", "dezembro"};
const QStringList NOMES_DIA{"segunda", "terça", "quarta", "quinta", "sexta", "sábado", "domingo"};

QRegularExpression re(const QString &p, bool semCaixa = false)
{
    QRegularExpression::PatternOptions o = QRegularExpression::UseUnicodePropertiesOption;
    if (semCaixa) o |= QRegularExpression::CaseInsensitiveOption;
    return QRegularExpression(p, o);
}
}

QString IrynCal::semAcento(const QString &t)
{
    const QString n = t.normalized(QString::NormalizationForm_D);
    QString r;
    r.reserve(n.size());
    for (const QChar c : n)
        if (c.category() != QChar::Mark_NonSpacing) r += c;
    return r;
}

IrynCal::Pedido IrynCal::entender(const QString &texto, const QDate &hoje)
{
    const QString original = texto.trimmed();
    QString t = semAcento(original.toLower());
    QString resto = original;
    QDate dia;
    bool temHora = false;
    int hh = 0, mm = 0;

    // tira o trecho achado do texto sem acento e do original (as posições são as mesmas)
    auto tirar = [&](const QString &padrao) {
        const QRegularExpressionMatch m = re(padrao).match(t);
        if (m.hasMatch()) {
            const qsizetype a = m.capturedStart(), b = m.capturedEnd();
            resto = (resto.left(a) + ' ' + resto.mid(b)).trimmed();
            t = (t.left(a) + ' ' + t.mid(b)).trimmed();
        }
        return m;
    };

    QRegularExpressionMatch m = tirar(R"(\b(?:as|a)?\s*(\d{1,2})\s*(?:h|:|horas?)\s*(\d{2})?\b)");
    if (m.hasMatch()) {
        temHora = true;
        hh = m.captured(1).toInt() % 24;
        mm = m.captured(2).isEmpty() ? 0 : m.captured(2).toInt();
    }
    if (tirar(R"(\bdepois de amanha\b)").hasMatch()) dia = hoje.addDays(2);
    else if (tirar(R"(\bamanha\b)").hasMatch()) dia = hoje.addDays(1);
    else if (tirar(R"(\bhoje\b)").hasMatch()) dia = hoje;
    if (!dia.isValid()) {
        m = tirar(R"(\b(\d{1,2})/(\d{1,2})(?:/(\d{2,4}))?\b)");
        if (m.hasMatch()) {
            int ano = m.captured(3).isEmpty() ? hoje.year() : m.captured(3).toInt();
            ano = ano < 100 ? ano + 2000 : ano;
            dia = QDate(ano, m.captured(2).toInt(), m.captured(1).toInt());
            if (dia.isValid() && m.captured(3).isEmpty() && dia < hoje)
                dia = QDate(ano + 1, dia.month(), dia.day());
        }
    }
    if (!dia.isValid()) {
        m = tirar(R"(\b(?:no\s+)?dia\s+(\d{1,2})(?:\s+de\s+()" + MESES.join('|') + R"())?\b)");
        if (m.hasMatch()) {
            const bool comMes = !m.captured(2).isEmpty();
            const int n = m.captured(1).toInt();
            const int mes = comMes ? MESES.indexOf(m.captured(2)) + 1 : hoje.month();
            dia = QDate(hoje.year(), mes, n);
            if (dia.isValid() && dia < hoje)
                dia = comMes ? QDate(hoje.year() + 1, mes, n)
                             : QDate(hoje.year() + (hoje.month() == 12 ? 1 : 0), hoje.month() % 12 + 1, n);
        }
    }
    if (!dia.isValid()) {
        m = tirar(R"(\b(?:na|no|nesta|neste|proxima|proximo)?\s*()" + DIAS.join('|') + R"()(?:-feira)?\b)");
        if (m.hasMatch()) {
            const int alvo = DIAS.indexOf(m.captured(1));
            int falta = ((alvo - (hoje.dayOfWeek() - 1)) % 7 + 7) % 7;
            if (!falta) falta = 7;
            dia = hoje.addDays(falta);
        }
    }
    Pedido r;
    if (!dia.isValid()) return r;
    static const QString VERBOS = QStringLiteral(
        R"(^(?:por favor\s+)?(?:me\s+)?(?:marca(?:r)?|agenda(?:r)?|cria(?:r)?|coloca(?:r)?|anota(?:r)?|lembra(?:r)?(?:\s+de)?|adiciona(?:r)?)\s+)");
    resto.replace(re(VERBOS, true), QString());
    // strip(' ,.-') do Python: só estes caracteres, dos dois lados
    static const QString PONTAS = QStringLiteral(" ,.-");
    qsizetype i = 0, j = resto.size();
    while (i < j && PONTAS.contains(resto[i])) ++i;
    while (j > i && PONTAS.contains(resto[j - 1])) --j;
    resto = resto.mid(i, j - i);
    resto.replace(re(R"(\s+(?:para|pra|no|na|de|em)$)", true), QString());
    resto = resto.trimmed();
    const QTime hora(hh, mm);
    if (temHora && !hora.isValid()) return r;          // minutos impossíveis (o 1.0 parava com erro)
    r.entendeu = true;
    r.titulo = resto.isEmpty() ? QStringLiteral("Compromisso") : resto.left(1).toUpper() + resto.mid(1);
    r.diaTodo = !temHora;
    r.inicio = QDateTime(dia, temHora ? hora : QTime(0, 0));
    const QString quando = dia == hoje ? QStringLiteral("hoje")
                           : dia == hoje.addDays(1)
                               ? QCoreApplication::translate("Lavyn", "amanhã")
                               : QStringLiteral("%1, %2/%3").arg(NOMES_DIA[dia.dayOfWeek() - 1]).arg(dia.day(), 2, 10, QChar('0')).arg(dia.month(), 2, 10, QChar('0'));
    r.frase = r.titulo + QStringLiteral(" · ") + quando
              + (temHora && mm ? QStringLiteral(" às %1h%2").arg(hh).arg(mm, 2, 10, QChar('0'))
                 : temHora     ? QStringLiteral(" às %1h").arg(hh)
                               : QStringLiteral(" (o dia todo)"));
    return r;
}
