// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
// os 7 dias (segunda a domingo) para marcar; marcados = [0..6]
Row {
    id: r
    property var marcados: []
    readonly property var letras: ["S", "T", "Q", "Q", "S", "S", "D"]
    readonly property var nomes: ["segunda", "terça", "quarta", "quinta", "sexta", "sábado", "domingo"]
    spacing: 6
    Repeater {
        model: 7
        Botao {
            required property int index
            readonly property bool sim: r.marcados.indexOf(index) >= 0
            texto: r.letras[index]; dica: r.nomes[index]
            implicitWidth: 36; implicitHeight: 36
            tipo: sim ? "cheio" : "tonal"
            onClicado: {
                const m = r.marcados.slice()
                if (sim) m.splice(m.indexOf(index), 1); else m.push(index)
                r.marcados = m.sort()
            }
        }
    }
}
