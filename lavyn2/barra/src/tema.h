// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <QColor>
#include <functional>
#include <QFileSystemWatcher>
#include <QObject>
#include <QTimer>
// As cores Lume: as mesmas do comum.py (papel de parede pelo matugen já guardado, ou as oficiais de reserva).
class Tema : public QObject {
    Q_OBJECT
    Q_PROPERTY(bool escuro MEMBER m_escuro NOTIFY mudou)
    Q_PROPERTY(bool animar MEMBER m_animar NOTIFY mudou)
    Q_PROPERTY(bool minimo MEMBER m_minimo NOTIFY mudou)          // "Leve e rápido": só esmaecer (100 ms), nada se move
    Q_PROPERTY(bool segundos MEMBER m_segundos NOTIFY mudou)
    Q_PROPERTY(QColor barra MEMBER barra NOTIFY mudou)
    Q_PROPERTY(QColor menu MEMBER menu NOTIFY mudou)
    Q_PROPERTY(QColor solido MEMBER solido NOTIFY mudou)
    Q_PROPERTY(QColor texto MEMBER texto NOTIFY mudou)
    Q_PROPERTY(QColor sub MEMBER sub NOTIFY mudou)
    Q_PROPERTY(QColor pri MEMBER pri NOTIFY mudou)
    Q_PROPERTY(QColor cont MEMBER cont NOTIFY mudou)
    Q_PROPERTY(QColor onCont MEMBER onCont NOTIFY mudou)
    Q_PROPERTY(QColor tonal MEMBER tonal NOTIFY mudou)
    Q_PROPERTY(QColor tonalHover MEMBER tonalHover NOTIFY mudou)
    Q_PROPERTY(QColor linha MEMBER linha NOTIFY mudou)
    Q_PROPERTY(QColor pilula MEMBER pilula NOTIFY mudou)
    Q_PROPERTY(QColor cartao MEMBER cartao NOTIFY mudou)
    Q_PROPERTY(QColor claro MEMBER claro NOTIFY mudou)
    Q_PROPERTY(QColor onPri MEMBER onPri NOTIFY mudou)
    // papéis do Material 3 que os programas do 2.0 usam (lavyn2/programas): a barra não precisa deles
    Q_PROPERTY(QColor secCont MEMBER secCont NOTIFY mudou)
    Q_PROPERTY(QColor onSecCont MEMBER onSecCont NOTIFY mudou)
    Q_PROPERTY(QColor ter MEMBER ter NOTIFY mudou)
    Q_PROPERTY(QColor onTer MEMBER onTer NOTIFY mudou)
    Q_PROPERTY(QColor terCont MEMBER terCont NOTIFY mudou)
    Q_PROPERTY(QColor onTerCont MEMBER onTerCont NOTIFY mudou)
    Q_PROPERTY(QColor contBaixo MEMBER contBaixo NOTIFY mudou)
    Q_PROPERTY(QColor contMaisAlto MEMBER contMaisAlto NOTIFY mudou)
    Q_PROPERTY(QColor contorno MEMBER contorno NOTIFY mudou)
    Q_PROPERTY(QString papelUrl READ papelUrl NOTIFY mudou)
    Q_PROPERTY(bool topoClaro MEMBER m_topoClaro NOTIFY mudou)
    // o papel claro ou escuro em cada pedaço da tela (32 x 18): os nomes dos ícones da mesa se adaptam (criador, 02/12/2026)
    Q_PROPERTY(QVariantList luzPapel MEMBER m_luzPapel NOTIFY mudou)
    Q_PROPERTY(bool comVidro READ comVidro NOTIFY mudou)
    // opção A (10/12/2026): sem blur do KWin na barra; a própria barra desenha o papel já borrado (barra) e a Mica (menus)
    Q_PROPERTY(bool comMica READ comMica NOTIFY mudou)
    Q_PROPERTY(QString papelBorradoUrl MEMBER m_borradoUrl NOTIFY borradoMudou)
    Q_PROPERTY(QString papelMicaUrl MEMBER m_micaUrl NOTIFY borradoMudou)
    // estilo da interface dos programas (08/12/2026): "a" cópia fiel do Material 3, "b" empresarial (padrão), "c" para
    // todos; ~/.config/lavyn/interface, escolhido nas Configurações. LAVYN_INTERFACE força, para as fotos.
    Q_PROPERTY(QString interface MEMBER m_interface NOTIFY mudou)
    Q_PROPERTY(bool diario MEMBER m_diario NOTIFY mudou)
    Q_PROPERTY(QColor tituloFundo MEMBER tituloFundo NOTIFY mudou)
    Q_PROPERTY(QColor tituloTexto MEMBER tituloTexto NOTIFY mudou)
    Q_PROPERTY(QColor corPrograma MEMBER corPrograma NOTIFY mudou)
    Q_PROPERTY(bool expressivo MEMBER m_expressivo NOTIFY mudou)
    // 10/12: ~/.config/lavyn/animacoes (expressivas|padrao|reduzidas|desligadas); quique = só "expressivas"
    Q_PROPERTY(QString animacoes MEMBER m_animacoes NOTIFY mudou)
    Q_PROPERTY(bool quique MEMBER m_quique NOTIFY mudou)
    // 10/12: cada efeito M3E com a sua chave em ~/.config/lavyn/efeitos-m3e.json
    Q_PROPERTY(bool efBrilhoToque MEMBER m_efBrilho NOTIFY mudou)
    Q_PROPERTY(bool efEsticar MEMBER m_efEsticar NOTIFY mudou)
    Q_PROPERTY(bool efZoomPapel MEMBER m_efZoom NOTIFY mudou)
    Q_PROPERTY(bool efLuzDesbloquear MEMBER m_efLuz NOTIFY mudou)
    Q_PROPERTY(bool efRelogioEncolhe MEMBER m_efRelogio NOTIFY mudou)
    Q_PROPERTY(bool efOndaCarga MEMBER m_efOnda NOTIFY mudou)
    Q_PROPERTY(QString paleta MEMBER m_paleta NOTIFY mudou)
    // estilo do Shell (08/12/2026): "classico" (padrão), "compacto" ou "moderno". Hoje segue o mesmo arquivo dos programas
    // (b = Clássico, a = Compacto, c = Moderno); para separar depois, basta mudar só estiloShell() (ex.: ler outro arquivo).
    Q_PROPERTY(QString estiloShell READ estiloShell NOTIFY mudou)
    // raio dos cartões do Shell (menu, painel, Hoje, rede…): 28 no Clássico e no Compacto, 32 no Moderno
    Q_PROPERTY(int raioCartao READ raioCartao NOTIFY mudou)
    Q_PROPERTY(QString fonte READ fonte CONSTANT)
    Q_PROPERTY(bool temPaletaFixa READ temPaletaFixa CONSTANT)
public:
    // programas com paleta própria (Unidades preto, Quadro cinza): aplicada DENTRO de ler(), antes da comparação, para
    // a cor do papel de parede nunca voltar por baixo sem aviso (09/12/2026: letras apagadas no Unidades)
    std::function<void(Tema &)> paletaFixa;
    bool temPaletaFixa() const { return bool(paletaFixa); }
    QColor tituloFundo, tituloTexto, corPrograma;   // interface 5 (09/12): o título segue o papel; o resto, a cor do ícone
    explicit Tema(QObject *pai = nullptr);
    QString fonte() const;
    void ler();
    QString papelUrl() const;
    void *ajustes() const { return m_ajustes; }
    QString temaDeIcones() const { return m_icones; }
    // o Compacto não usa vidro em nada (barra, menu, painel, avisos)
    bool comVidro() const { return !semVidro && estiloShell() != QLatin1String("compacto"); }
    QString estiloShell() const
    {
        return m_interface == QLatin1String("a") ? QStringLiteral("compacto")
            : m_interface == QLatin1String("c") ? QStringLiteral("moderno") : QStringLiteral("classico");
    }
    bool comMica() const { return m_mica && estiloShell() != QLatin1String("compacto"); }
    int raioCartao() const { return estiloShell() == QLatin1String("moderno") ? 32 : 28; }
    QVariantList m_luzPapel;
    QString m_interface = QStringLiteral("b");
    bool m_diario = false;
    bool m_expressivo = false;
    QString m_animacoes = QStringLiteral("expressivas"), m_paleta = QStringLiteral("tonal");
    bool m_quique = true, m_efBrilho = true, m_efEsticar = true, m_efZoom = true, m_efLuz = true, m_efRelogio = true, m_efOnda = true;
    bool m_minimo = false, m_escuro = false, m_animar = true, m_segundos = false, semVidro = false, m_topoClaro = false;
    QColor barra, menu, solido, texto, sub, pri, cont, onCont, tonal, tonalHover, linha, pilula, cartao, claro, onPri;
    QColor secCont, onSecCont, ter, onTer, terCont, onTerCont, contBaixo, contMaisAlto, contorno;
Q_SIGNALS:
    void mudou();
    void iconesMudaram();
    void borradoMudou();
private:
    QString papel() const;
    void calcularPaleta(const QString &destino, const QString &img);
    bool m_calculando = false;
    void *m_ajustes = nullptr, *m_fundo = nullptr;
    QString m_icones;
    QFileSystemWatcher m_vigia;
    QTimer m_logo;
    QTimer m_vidro;
    int m_tentativasVidro = 0;
    QByteArray m_retrato;            // o último estado publicado: mudou() só sai quando ele muda
    QString m_luzDe;                 // papel + data da luz já medida (não decodifica de novo sem precisar)
    QString m_marcaFormato;          // existência + data do ~/.config/formato-icones.json
    QByteArray retrato() const;
    void atualizarBorrado();
    bool m_mica = false;
    QString m_borradoUrl, m_micaUrl, m_borradoDe;
};
void *ajustesSeHouver(const char *esquema);
QString textoDoAjuste(void *ajustes, const char *chave);
