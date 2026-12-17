# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
programa_lavyn(lavyn2-calendario Lavyn.Calendario
    FONTES calendario/src/main.cpp calendario/src/dados.h calendario/src/dados.cpp calendario/src/regras.h
        calendario/src/regras.cpp
    QML calendario/qml/Main.qml calendario/qml/JanelaCalendario.qml calendario/qml/PaginaMes.qml calendario/qml/LadoDia.qml
        calendario/qml/CartaoAlerta.qml calendario/qml/PaginaLista.qml calendario/qml/PaginaAgenda.qml calendario/qml/PaginaTempo.qml
        calendario/qml/PaginaAjustes.qml calendario/qml/Chip.qml
    RECURSOS calendario/arte/calendario-folha.png)

# os feriados e a Iryn em C++, conferidos contra os do 1.0 (feriados.py e iryn_cal.py) por calendario/teste-regras.sh
qt_add_executable(teste-regras-calendario calendario/src/teste-regras.cpp calendario/src/regras.h calendario/src/regras.cpp)
target_link_libraries(teste-regras-calendario PRIVATE Qt6::Core)
