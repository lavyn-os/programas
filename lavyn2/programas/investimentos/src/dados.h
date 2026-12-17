// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
// Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
// Investimentos (Lavyn 2.0): SÓ INFORMA (regra da CVM). Lê os indicadores públicos do Banco Central (SGS, só leitura),
// faz as contas dos simuladores aqui no PC e guarda a carteira anotada pela pessoa em
// ~/.local/share/lavyn/investimentos/ (nada vai para servidor nenhum).
#pragma once
#include <QDate>
#include <QObject>
#include <QVariant>

class QNetworkAccessManager;

// as contas, sem nada de tela (testadas por teste-contas)
namespace Contas {
// alíquota do IR da renda fixa pelo prazo em dias (tabela regressiva): 22,5 / 20 / 17,5 / 15 %
double aliquotaIR(int dias);
// taxa ao ano (%) → ao mês (fração)
double mensal(double taxaAnual);
// poupança: com a Selic acima de 8,5 % a.a., 0,5 % ao mês; senão 70 % da Selic (sem a TR, que é quase zero)
double poupancaAnual(double selic);
// juros compostos com aporte no fim de cada mês: o saldo de cada mês (0..meses)
QList<double> serie(double inicial, double aporte, double taxaAnual, int meses);
// "1.234,56" ou "1234.56" → número (vazio ou inválido → 0)
double numero(const QString &texto);
// o maior valor aceito nos campos de dinheiro (R$ 1 trilhão); acima disso as contas perdem o sentido
constexpr double MAXIMO_VALOR = 1e12;
// "" quando o texto é um valor aceito; senão o aviso curto para mostrar embaixo do campo
QString erro(const QString &texto, double maximo);
QString dinheiro(double v);
}

class Dados : public QObject
{
    Q_OBJECT
    Q_PROPERTY(QVariantMap ind READ ind NOTIFY indMudou)
    Q_PROPERTY(QString estado READ estado NOTIFY indMudou)            // "", "buscando", "sem-internet"
    Q_PROPERTY(QString atualizado READ atualizado NOTIFY indMudou)    // "08/12 às 14:20" (vazio: nunca)
    Q_PROPERTY(QVariantMap historico READ historico NOTIFY historicoMudou)
    Q_PROPERTY(QVariantList carteira READ carteira NOTIFY carteiraMudou)
    Q_PROPERTY(double totalCarteira READ totalCarteira NOTIFY carteiraMudou)
public:
    explicit Dados(QObject *pai = nullptr);
    QVariantMap ind() const { return m_ind; }
    QString estado() const { return m_estado; }
    QString atualizado() const { return m_atualizado; }
    QVariantMap historico() const { return m_hist; }
    QVariantList carteira() const { return m_carteira; }
    double totalCarteira() const;

    Q_INVOKABLE void atualizar();
    Q_INVOKABLE void buscarHistorico(const QString &chave);
    Q_INVOKABLE QVariantMap juros(double inicial, double aporte, double taxaAnual, int meses) const;
    // poupança × CDB (pctCdi % do CDI) × Tesouro Selic, líquidos de IR
    Q_INVOKABLE QVariantList comparar(double valor, int meses, double pctCdi) const;
    Q_INVOKABLE QVariantMap reserva(double gasto, int meses, double guardado) const;
    Q_INVOKABLE double numero(const QString &t) const { return Contas::numero(t); }
    Q_INVOKABLE QString dinheiro(double v) const { return Contas::dinheiro(v); }
    Q_INVOKABLE QString erroValor(const QString &t) const { return Contas::erro(t, Contas::MAXIMO_VALOR); }
    Q_INVOKABLE QString erroTaxa(const QString &t) const { return Contas::erro(t, 1000); }
    Q_INVOKABLE QString porcento(double v) const;
    Q_INVOKABLE bool adicionar(const QString &nome, const QString &tipo, double valor, const QString &nota);
    Q_INVOKABLE bool mudarValor(const QString &id, double valor);
    Q_INVOKABLE void apagar(const QString &id);
    // provento (dividendo, juros sobre capital, rendimento de FII) recebido hoje: soma no item e guarda a lista
    Q_INVOKABLE bool registrarProvento(const QString &id, double valor);
    // a taxa usada nas contas: a do Banco Central se já veio, senão a última guardada, senão um valor de exemplo
    Q_INVOKABLE double taxa(const QString &chave) const;

signals:
    void indMudou();
    void historicoMudou();
    void carteiraMudou();

private:
    QString pasta() const;
    void lerTudo();
    void gravar(const QString &arquivo, const QByteArray &dados) const;
    void gravarCarteira() const;
    void gravarIndicadores() const;
    void pedir(const QString &url, std::function<void(const QList<QPair<QDate, double>> &)> pronto);

    QNetworkAccessManager *m_rede;
    QVariantMap m_ind;
    QVariantMap m_hist;
    QVariantList m_carteira;
    QString m_estado;
    QString m_atualizado;
    int m_faltam = 0;
    bool m_falhou = false;
    bool m_semRede = false;    // ensaio: LAVYN_INVESTIMENTOS_SEM_REDE=1
};
