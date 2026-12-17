# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
programa_lavyn(lavyn2-relogio Lavyn.Relogio
    FONTES relogio/src/main.cpp relogio/src/tipos-relogio.h relogio/src/dados.h relogio/src/dados.cpp relogio/src/iryn.h relogio/src/iryn.cpp
    QML relogio/qml/Main.qml relogio/qml/JanelaRelogio.qml relogio/qml/Agora.qml relogio/qml/Alarmes.qml
        relogio/qml/Mundo.qml relogio/qml/Timer.qml relogio/qml/Cronometro.qml relogio/qml/Acoes.qml relogio/qml/Foco.qml
        relogio/qml/Sono.qml relogio/qml/Iryn.qml relogio/qml/Tocando.qml relogio/qml/Dias.qml relogio/qml/Titulo.qml
    RECURSOS relogio/arte/relogio-pulso-folha.png)

# a Iryn do Relógio, conferida contra a do 1.0 (iryn_rel.py)
qt_add_executable(teste-iryn-relogio relogio/src/teste-iryn.cpp relogio/src/iryn.h relogio/src/iryn.cpp)
target_link_libraries(teste-iryn-relogio PRIVATE Qt6::Core)

# os dados do Relógio novo lidos e disparados pelo vigia do 1.0 (ensaio/teste-relogio.sh)
qt_add_executable(teste-dados-relogio relogio/src/teste-dados.cpp relogio/src/dados.h relogio/src/dados.cpp relogio/src/iryn.h
    relogio/src/iryn.cpp ${BARRA}/src/tema.h ${BARRA}/src/tema.cpp ${BARRA}/src/ajudante.h ${BARRA}/src/ajudante.cpp)
target_include_directories(teste-dados-relogio PRIVATE ${BARRA}/src)
target_link_libraries(teste-dados-relogio PRIVATE Qt6::Gui Qt6::Network KF6::WindowSystem -l:libgio-2.0.so.0 -l:libgobject-2.0.so.0 -l:libglib-2.0.so.0)
