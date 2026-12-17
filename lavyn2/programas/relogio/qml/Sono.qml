// SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
// SPDX-License-Identifier: GPL-3.0-or-later
import QtQuick
Rolagem {
    id: pag
    readonly property var s: Dados.d.sono
    function horas() {
        const d1 = Dados.horaOk(dormir.texto), a1 = Dados.horaOk(acordar.texto)
        if (!d1 || !a1) return ""
        const m = (((+a1.slice(0, 2)) * 60 + (+a1.slice(3))) - ((+d1.slice(0, 2)) * 60 + (+d1.slice(3))) + 1440) % 1440
        return Math.floor(m / 60) + "h" + String(m % 60).padStart(2, "0") + " de sono"
    }
    coluna.spacing: 24
    // 16/12 (catálogo M3E): o título grande encolhe ao rolar e vira uma barra fina presa no topo
    TituloFlexivel { lista: pag; grande: tit; texto: tit.titulo; visible: !!tit.titulo && opacity > 0 }
    Titulo { id: tit; titulo: qsTr("Sono"); sub: qsTr("Diga a que horas quer dormir e acordar. O Relógio avisa 30 minutos antes de dormir e cria o alarme de acordar.") }
    // lista agrupada (Material 3 Expressive)
    ListaGrupo {
        ItemLista { icone: "lavyn-sono-symbolic"; assunto: "lilas"; titulo: qsTr("Dormir às"); clicavel: false
                    Campo { id: dormir; width: 150; tamLetra: 28; texto: pag.s.dormir; dica: qsTr("HH:MM") } }
        ItemLista { icone: "lavyn-alarme-symbolic"; assunto: "laranja"; titulo: qsTr("Acordar às"); clicavel: false
                    Campo { id: acordar; width: 150; tamLetra: 28; texto: pag.s.acordar; dica: qsTr("HH:MM") } }
        ItemLista {
            icone: "lavyn-relogio-symbolic"; assunto: "azul"; clicavel: false
            titulo: qsTr("Usar a rotina de sono")
            detalhe: { dormir.texto; acordar.texto; return pag.horas() }
            Interruptor {
                controlado: true
                ligado: !!pag.s.ativo
                onMudou: (v) => {
                    const j = pag.Window.window
                    if (!Dados.sono(v, dormir.texto, acordar.texto)) { j.avisar(qsTr("Hora inválida. Use o formato 23:00.")); return }
                    j.avisar(v ? qsTr("Rotina de sono ligada.") : qsTr("Rotina de sono desligada."))
                }
            }
        }
    }
}
