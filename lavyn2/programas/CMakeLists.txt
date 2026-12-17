# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Os programas do Lavyn 2.0 em QML + C++ (decisão do criador, 02/12/2026: um por vez, começando pelo Relógio).
# Cada programa é um executável com a base comum (base/) e as peças da barra (cores, ícones, toque, movimento)
# compiladas junto: as MESMAS, sem cópia.
cmake_minimum_required(VERSION 3.25)
project(lavyn2-programas LANGUAGES CXX)
set(CMAKE_CXX_STANDARD 20)
set(CMAKE_AUTOMOC ON)
if(NOT CMAKE_BUILD_TYPE)
    set(CMAKE_BUILD_TYPE Release)
endif()
find_package(Qt6 6.8 REQUIRED COMPONENTS Core Gui DBus Network Qml Quick)
find_package(KF6WindowSystem REQUIRED)
qt_standard_project_setup(REQUIRES 6.8)
# Tecnologias de 08/12 (docs/lavyn-2.0/tecnologias-08-12.md): -fno-plt chama as funções do Qt direto, sem o
# trampolim da PLT; o qmlls (editor) acha os tipos dos módulos; LAVYN_LTO=ON otimiza o programa inteiro no link.
add_compile_options($<$<CONFIG:Release>:-fno-plt>)
set(QT_QML_GENERATE_QMLLS_INI ON)
option(LAVYN_LTO "otimização no link (mais lenta de compilar)" OFF)
if(LAVYN_LTO)
    set(CMAKE_INTERPROCEDURAL_OPTIMIZATION ON)
endif()
# link mais rápido quando houver mold ou lld (nenhum dos dois é obrigatório)
find_program(LAVYN_MOLD mold)
find_program(LAVYN_LLD ld.lld)
if(LAVYN_MOLD)
    add_link_options(-fuse-ld=mold)
elseif(LAVYN_LLD)
    add_link_options(-fuse-ld=lld)
endif()

set(BARRA ${CMAKE_CURRENT_SOURCE_DIR}/../barra)
set(BASE_CPP base/src/programa.h base/src/programa.cpp base/src/arquivos.h base/src/arquivos.cpp base/src/motorpy.h base/src/motorpy.cpp
    ${BARRA}/src/glib.h ${BARRA}/src/tema.h ${BARRA}/src/tema.cpp ${BARRA}/src/icones.h ${BARRA}/src/icones.cpp
    ${BARRA}/src/ajudante.h ${BARRA}/src/ajudante.cpp ${BARRA}/src/traducao.h ${BARRA}/src/traducao.cpp)
# a base em C++ compilada UMA vez e ligada em todos os programas (antes cada programa compilava os mesmos arquivos)
add_library(lavyn2-base OBJECT ${BASE_CPP})
target_compile_options(lavyn2-base PRIVATE -Wall -Wextra)
target_include_directories(lavyn2-base PUBLIC base/src ${BARRA}/src)
target_link_libraries(lavyn2-base PUBLIC Qt6::Gui Qt6::DBus Qt6::Network Qt6::Qml Qt6::Quick KF6::WindowSystem)
# os tipos da base (Tema, Ponte, Programa) para o compilador do QML de cada programa: base/src/tipos.h os registra
# como singletons com tipo no módulo do programa (QML_FOREIGN), então as ligações com eles viram C++
qt_extract_metatypes(lavyn2-base)
# as peças da barra entram com o nome curto (o mesmo arquivo, não uma cópia)
foreach(p Curvas Simbolo Toque Recorte)
    set_source_files_properties(${BARRA}/qml/${p}.qml PROPERTIES QT_RESOURCE_ALIAS ${p}.qml)
endforeach()
set_source_files_properties(${BARRA}/qml/Curvas.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set_source_files_properties(base/qml/Kit.qml PROPERTIES QT_QML_SINGLETON_TYPE TRUE)
set(BASE_QML ${BARRA}/qml/Curvas.qml ${BARRA}/qml/Simbolo.qml ${BARRA}/qml/Toque.qml ${BARRA}/qml/Recorte.qml)
foreach(p Kit Apresentacao BannerPrograma Vazio Cursor ObjetoReal Janela Botao Interruptor Campo Numero Escolha Dialogo Avisinho Anel Rolagem ItemTrilho Cartao Texto BoasVindas
          Forma Canto GrupoBotoes ItemLista ListaGrupo Navegacao BarraFlutuante ProgressoOnda Ilustracao
          Deslizante Marcar RodaSuave MenuTexto
          Circulo Orbita Pesquisa PesquisaTitulo BarraLateral Central Faixa CabecalhoPagina LinhaTempo ItemTempo Vivo
          Ligacao Carregando Cascata VidroLocal PopupAparelho
          VoltarPreditivo TituloFlexivel BuscaTela BotaoDividido BotaoMenuFlutuante IconePrograma RevelacaoCircular CartaoCresce
          FolhaDesktop MenuContexto CarrosselDesktop Mola CarrosselMascara Vitrine3D)
    set_source_files_properties(base/qml/${p}.qml PROPERTIES QT_RESOURCE_ALIAS ${p}.qml)
    list(APPEND BASE_QML base/qml/${p}.qml)
endforeach()

# programa_lavyn(<executável> <URI> FONTES ... QML ... [RECURSOS ...] [LIBS ...])
# RECURSOS: imagens do programa; no QML o caminho é o de dentro da pasta do programa (ex.: "arte/fundo.jpg")
function(programa_lavyn alvo uri)
    cmake_parse_arguments(P "" "" "FONTES;QML;LIBS;RECURSOS" ${ARGN})
    qt_add_executable(${alvo} base/src/tipos.h ${P_FONTES})
    target_link_libraries(${alvo} PRIVATE lavyn2-base)
    foreach(q ${P_QML})
        get_filename_component(n ${q} NAME)
        set_source_files_properties(${q} PROPERTIES QT_RESOURCE_ALIAS ${n})
    endforeach()
    # as imagens ficam ao lado dos QML, sem a pasta do programa: instalador/arte/x.png → "arte/x.png" no QML
    foreach(r ${P_RECURSOS})
        string(FIND ${r} "/" i)
        math(EXPR i "${i} + 1")
        string(SUBSTRING ${r} ${i} -1 n)
        set_source_files_properties(${r} PROPERTIES QT_RESOURCE_ALIAS ${n})
    endforeach()
    qt_add_qml_module(${alvo} URI ${uri} VERSION 1.0 QML_FILES ${BASE_QML} ${P_QML} RESOURCES ${P_RECURSOS} base/arte/granulado.png NO_PLUGIN)
    target_compile_options(${alvo} PRIVATE -Wall -Wextra)
    # as pastas das fontes do programa também: o registro de tipos gerado (…_qmltyperegistrations.cpp) inclui os .h pelo nome
    set(_pastas "")
    foreach(f ${P_FONTES})
        get_filename_component(d ${f} DIRECTORY)
        list(APPEND _pastas ${CMAKE_CURRENT_SOURCE_DIR}/${d})
    endforeach()
    list(REMOVE_DUPLICATES _pastas)
    target_include_directories(${alvo} PRIVATE base/src ${BARRA}/src ${_pastas})
    # glib, librsvg e cairo já estão em todo Lavyn; só as funções usadas são declaradas (barra/src/glib.h)
    target_link_libraries(${alvo} PRIVATE Qt6::Gui Qt6::DBus Qt6::Network Qt6::Qml Qt6::Quick KF6::WindowSystem
        -l:libgio-2.0.so.0 -l:libgobject-2.0.so.0 -l:libglib-2.0.so.0 -l:librsvg-2.so.2 -l:libcairo.so.2 ${P_LIBS})
endfunction()
# vigia_lavyn(<executável> FONTES ...): o ícone do programa na pílula do relógio (base/src/bandeja.h), num processo
# leve que fica a sessão inteira: só QtCore + QtDBus, sem QML, sem janela e sem a base dos programas
function(vigia_lavyn alvo)
    cmake_parse_arguments(P "" "" "FONTES" ${ARGN})
    qt_add_executable(${alvo} base/src/bandeja.h base/src/bandeja.cpp ${P_FONTES})
    target_compile_options(${alvo} PRIVATE -Wall -Wextra)
    target_include_directories(${alvo} PRIVATE base/src)
    target_link_libraries(${alvo} PRIVATE Qt6::Core Qt6::DBus)
endfunction()
# som e câmera (GStreamer, já em todo Lavyn): só nos programas que usam
set(MIDIA_CPP base/src/gst.h base/src/midia.h base/src/midia.cpp)
set(MIDIA_LIBS -l:libgstreamer-1.0.so.0 -l:libgstapp-1.0.so.0)

# cada programa tem o seu programa.cmake (programa_lavyn(...) e os testes dele): assim um não mexe no do outro
# -DSO=bloco;tempo compila só esses (enquanto outro programa está sendo escrito, ele não atrapalha)
set(SO "" CACHE STRING "só estes programas (vazio = todos)")
file(GLOB PROGRAMAS RELATIVE ${CMAKE_CURRENT_SOURCE_DIR} ${CMAKE_CURRENT_SOURCE_DIR}/*/programa.cmake)
if(SO)
    set(PROGRAMAS "")
    foreach(n ${SO})
        list(APPEND PROGRAMAS ${n}/programa.cmake)
    endforeach()
endif()
list(SORT PROGRAMAS)
foreach(p ${PROGRAMAS})
    include(${p})
endforeach()
