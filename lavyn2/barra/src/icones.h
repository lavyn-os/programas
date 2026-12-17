// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
#pragma once
#include <QImage>
#include <QQuickImageProvider>
#include <QStringList>
// image://app/<tema>/<arquivo> = ícone com o mesmo tamanho visível dos outros; image://mono/<cor>/<arquivo> = símbolo tingido
class Icones : public QQuickImageProvider {
public:
    explicit Icones(bool mono)
        : QQuickImageProvider(QQuickImageProvider::Image, ForceAsynchronousImageLoading), m_mono(mono) {}
    QImage requestImage(const QString &id, QSize *tamanho, const QSize &pedido) override;
private:
    bool m_mono;
};
// ícone do 2.0 (lavyn2/icones); vazio se ainda não foi desenhado
QString iconeNovo(const QString &nome);
// arquivo do ícone no tema (herança do index.theme, perto de 128 px ou escalável); vazio se não houver
QString acharIcone(const QString &tema, const QStringList &nomes, int tam = 256);   // 17/12: 256, o maior que se usa (visão, apresentação)
// os ícones da pilha do relógio de uma cor só: os claros (feitos para painel escuro) viram silhueta; os coloridos guardam o
// desenho de dentro (o que é claro fica vazado), para não virarem uma bola
void tingir(QImage &img, const QColor &cor);
