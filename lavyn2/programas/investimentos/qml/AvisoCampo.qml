// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// O aviso curto embaixo de um campo de número ("Use só números…"): só aparece quando há erro; a cor informa.
Texto {
    property string erro
    width: parent ? parent.width : implicitWidth
    visible: erro !== ""
    text: erro
    papel: "legenda"
    color: Kit.corAssunto("vermelho").tinta
    wrapMode: Text.Wrap
}
