#!/usr/bin/python3
# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
"""lavyn_ajustes — ler e aplicar as preferências do desktop Lavyn (usado pelo Matiz e pelo Boas-vindas)."""
import json
import os
import shutil
import subprocess
import threading
from pathlib import Path
from urllib.parse import unquote, urlparse

from gi.repository import Gio, GLib

HOME = Path.home()
EFEITOS_PESADOS = ['animacoes-suaves@local', 'blur-my-shell@aunetx']
# Perfis de desempenho (criador, 26/11/2026: "crie mais perfis de desempenho e até perfil de desabilitar modo
# avançado + efeitos"). O Matiz, o Fluxo, a Iryn e as boas-vindas usam estes mesmos quatro:
#   alto        tudo do Completo + processador e placa de vídeo no máximo o tempo todo (criador, 26/11/2026);
#               nunca é escolhido sozinho, só sugerido em PC potente
#   completo    desfoque + animações suaves + animações do sistema
#   equilibrado animações suaves, sem o desfoque (o que mais pesa sem placa de vídeo)
#   leve        sem desfoque e sem as animações extras (as do sistema continuam)
#   minimo      tudo desligado: efeitos, animações do sistema, widgets da área de trabalho e a Iryn avançada
#               (o modelo de IA não sobe). Para PCs com 1–2 GB de memória.
PERFIS = [('alto', 'Alto desempenho'), ('completo', 'Completo'), ('equilibrado', 'Equilibrado'), ('leve', 'Leve'), ('minimo', 'Mínimo')]
_DESLIGA = {'alto': [], 'completo': [], 'equilibrado': ['blur-my-shell@aunetx'], 'leve': EFEITOS_PESADOS,
            'minimo': EFEITOS_PESADOS + ['widgets-desktop@local']}
ARQ_PERFIL = HOME / '.config/lavyn/desempenho'
# Programas que ficam rodando escondidos desde a entrada na sessão (medido na VM, 26/11/2026). Os perfis mais leves
# deixam de abri-los: nada é desinstalado, só não sobe sozinho (~/.config/autostart com Hidden=true, marcado
# X-Lavyn-Perfil para o Lavyn saber que foi ele). Voltar a um perfil maior abre de novo.
#   org.gnome.Software            procura atualizações em segundo plano (70–160 MB); a Vitryn mostra ao abrir e o
#                                 Escudo instala as de segurança sozinho
#   org.gnome.Evolution-alarm-notify  avisos de compromissos do calendário (~25 MB + agenda ~35 MB)
#   lavyn-iryn-vigia              dicas da Iryn ao longo do dia (~22 MB)
#   org.lavyn.Envyn-receber       receber arquivos com o Envyn fechado (~29 MB); com o Envyn aberto continua recebendo
#   localsearch-3                 indexador de arquivos do GNOME (lê o disco todo em segundo plano; pesa muito com
#                                 512 MB); a busca do Arkyn procura direto nas pastas quando ele não está rodando
_SEGUNDO_PLANO = {
    'alto': [], 'completo': [], 'equilibrado': ['org.gnome.Software'],
    'leve': ['org.gnome.Software'],
    'minimo': ['org.gnome.Software', 'org.gnome.Evolution-alarm-notify', 'lavyn-iryn-vigia', 'org.lavyn.Envyn-receber',
               'localsearch-3'],
}
_PARAR = {'org.gnome.Software': ['gnome-software', '--quit'],
          'org.gnome.Evolution-alarm-notify': ['pkill', '-f', 'evolution-alarm-notify'],
          'lavyn-iryn-vigia': ['pkill', '-f', '/usr/lib/lavyn/iryn/vigia.py'],
          'org.lavyn.Envyn-receber': ['pkill', '-f', 'envyn.py --fundo'],
          'localsearch-3': ['pkill', '-x', 'localsearch-3']}


def _segundo_plano(tipo):
    """liga/desliga os programas escondidos do perfil, sem mexer em escolhas que a própria pessoa fez"""
    pasta = HOME / '.config/autostart'
    for nome in _PARAR:
        meu = pasta / f'{nome}.desktop'
        sistema = Path(f'/etc/xdg/autostart/{nome}.desktop')
        do_lavyn = meu.exists() and 'X-Lavyn-Perfil=' in meu.read_text(errors='ignore')
        if nome in _SEGUNDO_PLANO.get(tipo, []):
            if meu.exists() and not do_lavyn:
                continue                                  # a pessoa já tem um atalho próprio: respeita
            if not sistema.exists() and not do_lavyn:
                continue                                  # esta edição não traz esse programa: nada a desligar
            try:
                pasta.mkdir(parents=True, exist_ok=True)
                meu.write_text('[Desktop Entry]\nType=Application\nName=' + nome + '\nHidden=true\n'
                               'X-Lavyn-Perfil=' + tipo + '\n')
            except OSError:
                continue
            try:
                subprocess.run(_PARAR[nome], capture_output=True, timeout=10)
            except (OSError, subprocess.TimeoutExpired):
                pass                                      # o programa não existe nesta edição (ex.: gnome-software)
        elif do_lavyn:
            meu.unlink(missing_ok=True)
            if sistema.exists():
                try:
                    subprocess.Popen(['gio', 'launch', str(sistema)], stdout=subprocess.DEVNULL,
                                     stderr=subprocess.DEVNULL, start_new_session=True)
                except OSError:
                    pass


def memoria_gb():
    try:
        with open('/proc/meminfo') as f:
            return int(f.readline().split()[1]) / 1024 / 1024
    except (OSError, ValueError, IndexError):
        return 8.0


def perfil_recomendado(mem=None, nucleos=None, sem_placa=None):
    """pela memória, pela placa de vídeo (o 60-lavyn-video marca GSK_RENDERER=cairo quando não há placa) e pelos
    núcleos (criador, 26/11/2026: "tem como detectar um PC potente e usar qualidade máxima?"). Igual ao
    desempenho-vigia.recomendado (que roda sem abrir o GNOME)."""
    mem = memoria_gb() if mem is None else mem
    nucleos = (os.cpu_count() or 1) if nucleos is None else nucleos
    sem_placa = os.environ.get('GSK_RENDERER') == 'cairo' if sem_placa is None else sem_placa
    if mem <= 2.5:
        return 'minimo'
    if mem <= 4.5 or sem_placa or nucleos <= 2:
        return 'leve'
    if mem <= 7.0:
        return 'equilibrado'
    return 'completo'                 # 8 GB ou mais, placa de vídeo e 3+ núcleos: qualidade máxima


ARQ_AUTO = HOME / '.config/lavyn/desempenho-auto'


def desempenho_automatico():
    """o vigia (lavyn-desempenho.service) troca o perfil sozinho quando fica lento? (padrão: sim)"""
    try:
        return ARQ_AUTO.read_text().strip() != 'nao'
    except OSError:
        return True


def sombras_ligadas():
    """"Desativar sombras" (criador, 27/11/2026): ~/.config/lavyn/sombras = nao tira as sombras do shell e dos apps"""
    try:
        return (PREFS / 'sombras').read_text().strip() != 'nao'
    except OSError:
        return True


def definir_sombras(ligadas):
    _gravar_pref('sombras', 'sim' if ligadas else 'nao')     # o shell acompanha na hora; os apps, ao abrir de novo


def definir_desempenho_automatico(ligado):
    ARQ_AUTO.parent.mkdir(parents=True, exist_ok=True)
    ARQ_AUTO.write_text('sim\n' if ligado else 'nao\n')


def perfil_atual():
    try:
        p = ARQ_PERFIL.read_text().strip()
        if p in dict(PERFIS):
            return p
    except OSError:
        pass
    return None
FORMATOS = [('circle', 'Círculo'), ('squircle', 'Arredondado'), ('square', 'Quadrado'), ('original', 'Original')]
# 08/12/2026 (criador: "quero os 3 tipos de icones, a, b e c" / "no menu vai ter a opcao de scolher"): os estilos novos
# dos ícones dos programas do Lavyn 2.0 (lavyn2/ferramentas/icones-estilos.py). "classico" = os de hoje, no formato acima.
# A forma continua a do formato adaptativo acima (círculo, arredondado ou quadrado); o estilo muda só as cores.
ESTILOS_LUME = [('classico', 'Clássico'), ('estilo-a', 'Pastel'), ('estilo-b', 'Grafite'), ('estilo-c', 'Sintonia')]
# 08/12/2026 (criador: "poderiamos deixar os 3 estilos de interface pra configurar no menu"): o estilo da interface dos
# programas do 2.0 (docs/lavyn-2.0/diretrizes-m3-lavyn.md). B (Pro) é o padrão escolhido por ele.
INTERFACES = [('a', 'Compacto'), ('b', 'Padrão'), ('c', 'Moderno')]   # nomes comerciais (criador: "bota outro nome")
ARQ_INTERFACE = HOME / '.config/lavyn/interface'


def interface():
    try:
        v = ARQ_INTERFACE.read_text().strip()
    except OSError:
        v = ''
    return v if v in dict(INTERFACES) else 'b'


def definir_interface(v):
    if v not in dict(INTERFACES):
        return
    ARQ_INTERFACE.parent.mkdir(parents=True, exist_ok=True)
    novo = ARQ_INTERFACE.with_name('interface.novo')
    novo.write_text(v + '\n')
    os.replace(novo, ARQ_INTERFACE)           # de uma vez: os programas vigiam a pasta e releem o tema
# como a Iryn trata os ícones fora do padrão (os dos apps nativos do Lavyn nunca mudam)
# "Tons" e "Coloridos" redesenhavam logotipos de outras empresas: saíram (criador, 30/11/2026)
ESTILOS_ICONE = [('formato', 'Só o formato')]
ARQ_ORIGINAIS = HOME / '.config/lavyn/icones-originais'
# Estilo de quem nunca escolheu. É o MESMO do shell (controles-desktop/formato.js, ESTILO_PADRAO) e do arquivo que vem
# em /etc/skel: mude nos três juntos. Antes cada leitor tinha o seu (o painel rápido dizia "Tons", o resto dizia "Só o
# formato") e escolher um formato no painel ligava o "Tons" sozinho (bug 12 de 27/11/2026).
ESTILO_PADRAO = 'formato'
ARQ_FORMATO = HOME / '.config/formato-icones.json'
PREFS = HOME / '.config/lavyn'      # preferências do Lavyn Shell (o shell vigia esta pasta e aplica na hora)
PASTAS_PAPEIS = ['/usr/share/backgrounds/lavyn', str(HOME / '.local/share/backgrounds')]
PASTAS_SONS = ['/usr/share/sounds', str(HOME / '.local/share/sounds')]
CHAVE_PAINEL = '/org/gnome/shell/extensions/dash-to-panel/panel-sizes'


def gs(schema):
    try:
        if Gio.SettingsSchemaSource.get_default().lookup(schema, True):
            return Gio.Settings.new(schema)
    except Exception:  # noqa: BLE001
        pass
    return None


def _dconf_ler(chave):
    return subprocess.run(['dconf', 'read', chave], capture_output=True, text=True).stdout.strip()


def _dconf_escrever(chave, valor):
    subprocess.run(['dconf', 'write', chave, valor], capture_output=True)


# ───────── leitura ─────────

def ler():
    i = gs('org.gnome.desktop.interface')
    som = gs('org.gnome.desktop.sound')
    shell = gs('org.gnome.shell')
    fundo = gs('org.gnome.desktop.background')
    ativas = list(shell.get_strv('enabled-extensions')) if shell else []
    fj = _formato_atual()
    formato = fj['formato'] if fj['ativo'] else 'original'
    estilo = fj['estilo']
    try:
        tamanhos = json.loads(json.loads(_dconf_ler(CHAVE_PAINEL).replace("'", '"')) or '{}')
        painel = int(next(iter(tamanhos.values()), 56)) if isinstance(tamanhos, dict) else 56
    except (ValueError, TypeError):
        painel = 56
    try:
        cores = (HOME / '.config/lavyn/cores').read_text().strip()
    except OSError:
        cores = 'papel'
    return {
        'tema': (lambda v: 'default' if v == 'prefer-light' else v)(i.get_string('color-scheme')) if i else 'default',
        'painel': painel,
        'formato': formato,
        'estilo_icones': estilo,
        'widgets': _pref('widgets-barra', 'sim') != 'nao',
        'ocultar': _pref('ocultar-barra', 'nao') == 'sim',
        'iryn': _pref('iryn-presente', 'sim') != 'nao',
        'bloqueio_widgets': _pref('bloqueio-widgets', 'sim') != 'nao',
        'material': cores != 'fixas',
        'efeitos': perfil_atual() or ('completo' if all(u in ativas for u in EFEITOS_PESADOS) else 'leve'),
        'sons': som.get_boolean('event-sounds') if som else True,
        'tema_sons': som.get_string('theme-name') if som else 'estelar',
        'papel': unquote(urlparse(fundo.get_string('picture-uri')).path) if fundo else '',
    }


def papeis():
    lista = []
    for pasta in PASTAS_PAPEIS:
        p = Path(pasta)
        if p.is_dir():
            lista += sorted(str(f) for f in p.iterdir() if f.suffix.lower() in ('.png', '.jpg', '.jpeg', '.webp'))
    return lista


def temas_de_som():
    """[(id, nome)] dos temas de som instalados (só os que têm pasta de sons própria)."""
    temas = []
    for pasta in PASTAS_SONS:
        p = Path(pasta)
        if not p.is_dir():
            continue
        for d in sorted(p.iterdir()):
            idx = d / 'index.theme'
            if idx.exists() and d.name not in ('freedesktop', 'default'):
                nome = d.name
                for linha in idx.read_text(errors='ignore').splitlines():
                    if linha.startswith('Name='):
                        nome = linha[5:].strip()
                        break
                temas.append((d.name, nome))
    return temas


def som_de_exemplo(tema, evento='lavyn-window-open'):
    for pasta in PASTAS_SONS:
        for sub in ('stereo', ''):
            for ext in ('.wav', '.oga', '.ogg'):
                f = Path(pasta) / tema / sub / (evento + ext)
                if f.exists():
                    return str(f)
    return None


def tocar(arquivo):
    if not arquivo:
        return
    for prog in ('pw-play', 'paplay', 'aplay'):
        if shutil.which(prog):
            subprocess.Popen([prog, arquivo], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
            return


# ───────── aplicação (cada uma vale na hora) ─────────

def definir_tema(valor):
    i = gs('org.gnome.desktop.interface')
    if i:
        # no GNOME 48, "default" deixa o shell escuro: o claro do Lavyn é sempre "prefer-light"
        i.set_string('color-scheme', 'prefer-light' if valor == 'default' else valor)


def definir_painel(px):
    try:
        atual = json.loads(json.loads(_dconf_ler(CHAVE_PAINEL).replace("'", '"')) or '{}')
    except (ValueError, TypeError):
        atual = {}
    if not isinstance(atual, dict):
        atual = {}
    novo = {k: int(px) for k in atual} | {str(n): int(px) for n in range(4)}
    _dconf_escrever(CHAVE_PAINEL, "'" + json.dumps(novo) + "'")


def _formato_atual():
    """A escolha gravada, sempre com os três campos (o que faltar ou vier estranho vale o padrão)."""
    try:
        gravado = json.loads(ARQ_FORMATO.read_text())
    except (OSError, ValueError):
        gravado = None
    if not isinstance(gravado, dict):
        gravado = {}
    formato, estilo = gravado.get('formato'), gravado.get('estilo')
    return {'ativo': gravado.get('ativo') is not False,
            'formato': formato if formato in ('circle', 'squircle', 'square') else 'circle',
            'estilo': estilo if estilo in dict(ESTILOS_ICONE) else ESTILO_PADRAO}


def _gravar_formato(escolha):
    """Grava de uma vez (arquivo novo + troca de nome): o shell e a Iryn vigiam este arquivo e não podem lê-lo pela
    metade (leriam "círculo" no meio de uma troca para quadrado e redesenhariam tudo duas vezes)."""
    ARQ_FORMATO.parent.mkdir(parents=True, exist_ok=True)
    novo = ARQ_FORMATO.with_name(ARQ_FORMATO.name + '.novo')
    novo.write_text(json.dumps(escolha))
    os.replace(novo, ARQ_FORMATO)


def _lume_atual():
    try:
        v = json.loads(ARQ_FORMATO.read_text()).get('lume')
    except (OSError, ValueError, AttributeError):
        v = None
    return v if v in dict(ESTILOS_LUME) else 'classico'


def definir_formato(f):
    atual = _formato_atual()            # guarda o estilo da Iryn ao trocar o formato
    _gravar_formato({'ativo': f != 'original', 'formato': f if f != 'original' else 'circle',
                     'estilo': atual['estilo'], 'lume': _lume_atual()})   # 09/12: o formato não apaga mais o estilo A/B/C


def definir_estilo_lume(v):
    """Estilo A, B ou C dos ícones dos programas do Lavyn 2.0 (o 1.0 ignora o campo "lume")."""
    if v not in dict(ESTILOS_LUME):
        return
    atual = _formato_atual()
    _gravar_formato({**atual, 'lume': v})


def estilo_lume():
    return _lume_atual()


# os widgets da barra, em grupos (shell/widgets.py e widgets_mais.py): id e nome
WIDGETS_BARRA = [
    ('Música e vídeo', [('midia', 'Música'), ('web', 'Vídeo e áudio da web'), ('radio', 'Rádio'), ('som', 'Som')]),
    ('Dia a dia', [('clima', 'Clima'), ('agenda', 'Próximo compromisso'), ('nota', 'Nota rápida'), ('calculadora', 'Calculadora'),
                   ('copiado', 'Copiado'), ('download', 'Download'), ('lua', 'Lua'), ('cor', 'Cor da tela')]),
    ('Tempo', [('tempo', 'Tempo da Iryn'), ('foco', 'Foco'), ('cronometro', 'Cronômetro'), ('pausa', 'Pausa')]),
    ('Computador', [('desempenho', 'Desempenho'), ('internet', 'Internet'), ('disco', 'Espaço no disco'),
                    ('janelas', 'Organizar janelas')]),
    ('Joguinhos', [('pulo', 'Pulo'), ('mira', 'Mira'), ('reflexo', 'Reflexo'), ('sequencia', 'Sequência'),
                   ('toca', 'Toca-toca')]),
]
ARQ_WIDGETS_OCULTOS = HOME / '.config/lavyn/widgets-ocultos.json'


def widgets_ocultos():
    try:
        d = json.loads(ARQ_WIDGETS_OCULTOS.read_text())
        return {x for x in d if isinstance(x, str)}
    except (OSError, ValueError, TypeError):
        return set()


def definir_widget_visivel(wid, sim):
    """chamada e gravação de tela não entram na lista: são avisos de privacidade e aparecem sempre"""
    d = widgets_ocultos()
    (d.discard if sim else d.add)(wid)
    ARQ_WIDGETS_OCULTOS.parent.mkdir(parents=True, exist_ok=True)
    novo = ARQ_WIDGETS_OCULTOS.with_name(ARQ_WIDGETS_OCULTOS.name + '.novo')
    novo.write_text(json.dumps(sorted(d)))
    os.replace(novo, ARQ_WIDGETS_OCULTOS)


def icones_originais():
    return ARQ_ORIGINAIS.exists()


def definir_icones_originais(sim):
    """ligado: os programas de outras empresas aparecem sem a base branca ou escura"""
    if sim:
        ARQ_ORIGINAIS.parent.mkdir(parents=True, exist_ok=True)
        ARQ_ORIGINAIS.touch()
    else:
        ARQ_ORIGINAIS.unlink(missing_ok=True)


def definir_estilo_icones(estilo):
    atual = _formato_atual()
    _gravar_formato({'ativo': True, 'formato': atual['formato'], 'estilo': estilo, 'lume': _lume_atual()})


def restaurar_formato():
    """Volta ao que vem de fábrica: círculo, no estilo padrão (Configurações › Restaurar)."""
    _gravar_formato({'ativo': True, 'formato': 'circle', 'estilo': ESTILO_PADRAO})


def _pref(nome, padrao):
    try:
        return (PREFS / nome).read_text().strip()
    except OSError:
        return padrao


def _gravar_pref(nome, valor):
    PREFS.mkdir(parents=True, exist_ok=True)
    (PREFS / nome).write_text(valor)


def definir_widgets(ligado):
    _gravar_pref('widgets-barra', 'sim' if ligado else 'nao')


def definir_ocultar(ligado):
    _gravar_pref('ocultar-barra', 'sim' if ligado else 'nao')


def definir_bloqueio_widgets(ligado):
    _gravar_pref('bloqueio-widgets', 'sim' if ligado else 'nao')


def definir_iryn(ligado):
    _gravar_pref('iryn-presente', 'sim' if ligado else 'nao')


def definir_efeitos(tipo):
    """aplica um dos PERFIS (aceita também os nomes antigos: completo/leve)"""
    if tipo not in dict(PERFIS):
        tipo = 'leve'
    s = gs('org.gnome.shell')
    if s:
        desliga = _DESLIGA[tipo]
        liga = [u for u in EFEITOS_PESADOS + ['widgets-desktop@local'] if u not in desliga]
        ativas = [u for u in s.get_strv('enabled-extensions') if u not in desliga]
        ativas += [u for u in liga if u not in ativas]
        s.set_strv('enabled-extensions', ativas)
    i = gs('org.gnome.desktop.interface')
    if i:
        i.set_boolean('enable-animations', tipo != 'minimo')
    # grava agora: quem chama pode ser um processo curto (vigia de desempenho, primeira sessão, Iryn) e o GSettings
    # grava depois, em segundo plano — sem isto a última mudança se perdia ao sair (achado no estresse, 26/11/2026)
    Gio.Settings.sync()
    _segundo_plano(tipo)
    # o arquivo do perfil por último: se a troca for interrompida no meio (PC no limite), o perfil antigo continua
    # valendo e o vigia tenta de novo, em vez de ficar meio aplicado
    try:
        ARQ_PERFIL.parent.mkdir(parents=True, exist_ok=True)
        ARQ_PERFIL.write_text(tipo + '\n')
    except OSError:
        pass
    _energia(tipo)
    if tipo == 'minimo':            # a Iryn avançada (modelo de IA) não sobe neste perfil: para o motor se estiver rodando
        try:
            subprocess.run(['pkill', '-f', 'llama-server'], capture_output=True, timeout=10)
        except (OSError, subprocess.TimeoutExpired):
            pass


# modo de energia do processador (power-profiles-daemon) de cada perfil — o mesmo que o Fluxo já usava
ENERGIA = {'alto': 'performance', 'completo': 'performance', 'equilibrado': 'balanced', 'leve': 'power-saver',
           'minimo': 'power-saver'}


def _energia(tipo):
    """Processador (todos os perfis) e placa de vídeo NVIDIA (só o Alto desempenho fica no máximo)."""
    import shutil
    if shutil.which('powerprofilesctl'):
        try:
            disp = subprocess.run(['powerprofilesctl', 'list'], capture_output=True, text=True, timeout=5).stdout
            modo = ENERGIA.get(tipo, 'balanced')
            subprocess.run(['powerprofilesctl', 'set', modo if modo in disp else 'balanced'], capture_output=True,
                           timeout=5)
        except (OSError, subprocess.TimeoutExpired):
            pass
    # NVIDIA com o driver da própria NVIDIA: "preferir desempenho máximo" (PowerMizer). Funciona na sessão X11;
    # no Wayland o driver decide sozinho e isto não faz nada (sem erro).
    if shutil.which('nvidia-settings') and os.environ.get('DISPLAY'):
        try:
            subprocess.run(['nvidia-settings', '-a', f'[gpu:0]/GpuPowerMizerMode={1 if tipo == "alto" else 0}'],
                           capture_output=True, timeout=8)
        except (OSError, subprocess.TimeoutExpired):
            pass


def pc_potente():
    """Placa de vídeo própria (NVIDIA ou AMD) e 16 GB ou mais: o Lavyn só SUGERE o Alto desempenho, nunca liga."""
    try:
        mem = os.sysconf('SC_PAGE_SIZE') * os.sysconf('SC_PHYS_PAGES') / 2 ** 30
    except (ValueError, OSError):
        return False
    try:
        placas = [open(os.path.join('/sys/class/drm', d, 'device', 'vendor')).read().strip()
                  for d in os.listdir('/sys/class/drm') if d.startswith('card') and '-' not in d]
    except OSError:
        placas = []
    return mem >= 15 and any(v in ('0x10de', '0x1002') for v in placas)


def na_bateria():
    """True se é notebook e está fora da tomada."""
    try:
        for d in os.listdir('/sys/class/power_supply'):
            base = os.path.join('/sys/class/power_supply', d)
            if open(os.path.join(base, 'type')).read().strip() == 'Mains':
                return open(os.path.join(base, 'online')).read().strip() == '0'
    except OSError:
        pass
    return False


def definir_sons(ligado):
    s = gs('org.gnome.desktop.sound')
    if s:
        s.set_boolean('event-sounds', bool(ligado))


def definir_tema_sons(tema):
    s = gs('org.gnome.desktop.sound')
    if s:
        s.set_string('theme-name', tema)


def definir_material(ligado):
    """Ligado: cores do papel de parede. Desligado: esquema azul oficial do Lavyn (#106681)."""
    arq = HOME / '.config/lavyn/cores'
    arq.parent.mkdir(parents=True, exist_ok=True)
    arq.write_text('papel\n' if ligado else 'fixas\n')
    subprocess.run(['systemctl', '--user', 'enable', '--now', 'material-you.service'], capture_output=True)
    aplicar = Path('/usr/lib/lavyn/material-you/aplicar')
    if aplicar.exists():
        subprocess.Popen([str(aplicar)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)


def definir_papel(caminho):
    f = gs('org.gnome.desktop.background')
    if f:
        uri = Path(caminho).as_uri()
        f.set_string('picture-uri', uri)
        f.set_string('picture-uri-dark', uri)
    s = gs('org.gnome.desktop.screensaver')
    if s:
        s.set_string('picture-uri', Path(caminho).as_uri())


def versao_sistema():
    try:
        dados = dict(l.split('=', 1) for l in Path('/etc/os-release').read_text().splitlines() if '=' in l)
        return dados.get('PRETTY_NAME', 'Lavyn OS').strip('"')
    except OSError:
        return 'Lavyn OS'


# ───────── primeira vez: o Matiz deixa o desktop exatamente como o Lavyn foi aprovado ─────────
EXTENSOES_LAVYN = ['lavyn-barra@lavyn', 'ubuntu-appindicators@ubuntu.com',
                   'user-theme@gnome-shell-extensions.gcampax.github.com', 'animacoes-suaves@local',
                   'controles-desktop@local', 'bandeja-relogio@local', 'shell-polish@local', 'widgets-desktop@local',
                   'blur-my-shell@aunetx', 'lavyn-sons@lavyn', 'lavyn-sessao@lavyn',
                   'lavyn-menu@lavyn', 'lavyn-avisos@lavyn', 'lavyn-congelar@lavyn']


def configurar_lavyn():
    """Chamado pelo Boas-vindas (lavyn-matiz --primeira-vez). Aplica tudo o que foi aprovado para o Lavyn Shell."""
    feitos = []
    # ícones: círculo, no estilo padrão (ESTILO_PADRAO, "Só o formato": o desenho original encaixado no formato).
    # Só para quem ainda não tem o arquivo; quem vem do /etc/skel já chega com ele. Até 28/11/2026 este trecho dizia
    # "Coloridos" (pedido de 26/11/2026: "ícones de terceiros têm que respeitar o desenho"), mas nunca valeu, porque o
    # arquivo do skel sempre existia; depois do "Firefox feio" e do "Chrome azul sem nada" de 27/11 a Iryn deixou de
    # redesenhar logotipos. Tons e Coloridos continuam como opção nas Configurações e no painel rápido.
    if not ARQ_FORMATO.exists():
        restaurar_formato()
    feitos.append('ícones')
    # preferências do Lavyn Shell (só cria o que ainda não existe: respeita o que a pessoa já escolheu)
    for nome, valor in (('widgets-barra', 'sim'), ('ocultar-barra', 'nao'), ('iryn-presente', 'sim'),
                        ('botao-menu', 'h7'), ('aviso-animacao', 'a'), ('cores', 'papel')):
        if not (PREFS / nome).exists():
            _gravar_pref(nome, valor)
    feitos.append('barra, widgets e Iryn')
    # tema claro de verdade no GNOME 48 e todas as extensões do Lavyn Shell ligadas
    i = gs('org.gnome.desktop.interface')
    if i and i.get_string('color-scheme') == 'default':
        i.set_string('color-scheme', 'prefer-light')
    # tema GTK do Lavyn (claro ou escuro conforme o modo) e ícones do Lavyn
    if i:
        escuro = i.get_string('color-scheme') == 'prefer-dark'
        i.set_string('gtk-theme', 'Lavyn-Escuro' if escuro else 'Lavyn')
        # ícones próprios do Lavyn (aprovados em 25/11/2026); o Vector saiu da ISO (sem licença)
        if i.get_string('icon-theme') in ('', 'Adwaita', 'Vector', 'Vector-dark'):
            i.set_string('icon-theme', 'Lavyn')
    shell = gs('org.gnome.shell')
    if shell:
        shell.set_boolean('disable-user-extensions', False)
        ativas = list(shell.get_strv('enabled-extensions'))
        for u in EXTENSOES_LAVYN:
            if u not in ativas:
                ativas.append(u)
        shell.set_strv('enabled-extensions', ativas)
    # PC fraco: o perfil recomendado já vale desde a primeira entrada (as boas-vindas ainda deixam trocar)
    if perfil_atual() is None:
        try:
            definir_efeitos(perfil_recomendado())
        except Exception:  # noqa: BLE001
            pass
    feitos.append('Lavyn Shell')
    # cores do papel de parede (Material You) e ícones recriados pela Iryn, em segundo plano
    aplicar = Path('/usr/lib/lavyn/material-you/aplicar')
    if aplicar.exists():
        subprocess.Popen([str(aplicar)], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.Popen(['systemctl', '--user', 'enable', '--now', 'material-you.service',
                      'lavyn-iryn-icones.path'], stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    subprocess.Popen(['python3', '/usr/lib/lavyn/iryn/iryn-icones.py', '--auto'],
                     stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL)
    feitos.append('cores e ícones')
    Gio.Settings.sync()          # a primeira sessão é um processo curto: grava tudo antes de sair
    return feitos


# ───────── tela de login: papel de parede próprio e cores do tema ─────────
def cor_do_tema():
    """Cor de destaque atual do Lavyn (gerada do papel de parede), clareada para ler bem no login escuro."""
    import re as _re
    cor = '#8BD0EE'
    try:
        css = (PREFS / 'shell-cores.css').read_text()
        m = _re.search(r'lavyn-iryn-botao\.principal \{ background-color: (#[0-9A-Fa-f]{6})', css)
        if m:
            cor = m.group(1)
    except OSError:
        pass
    r, g, b = (int(cor[i:i + 2], 16) for i in (1, 3, 5))
    if 0.2126 * r + 0.7152 * g + 0.0722 * b < 150:            # escura demais para o fundo do login
        r, g, b = (round(v + (255 - v) * 0.55) for v in (r, g, b))
    return f'#{r:02X}{g:02X}{b:02X}'


LOGIN_FUNDO_PADRAO = '/usr/share/backgrounds/lavyn/lavyn-formas-escuro.png'   # o FUNDO_PADRAO da lavyn-login
MATUGEN = '/usr/lib/lavyn/material-you/matugen'


def cores_do_login(fundo=None):
    """as cores Lume da tela de entrar (que é sempre escura), tiradas do papel DELA (a imagem escolhida ou a padrão)
    pelo mesmo matugen do Lavyn, sem gravar nada (--dry-run): (destaque, sobre o destaque, tonal, sobre o tonal).
    Com "cores fixas" (Configurações › Cores Lume desligado), o azul oficial #106681. Sem o matugen, None (o
    ajudante tira as outras da cor do tema)."""
    import tempfile
    try:
        fixas = (PREFS / 'cores').read_text().strip() == 'fixas'
    except OSError:
        fixas = False
    img = fundo or LOGIN_FUNDO_PADRAO
    if not os.access(MATUGEN, os.X_OK) or (not fixas and not os.path.isfile(img)):
        return None
    args = [MATUGEN, 'color', 'hex', '#106681'] if fixas else [MATUGEN, 'image', img, '--source-color-index', '0']
    try:
        with tempfile.NamedTemporaryFile('w', suffix='.toml') as conf:   # sem modelos: o matugen não grava nada
            conf.write('[config]\n\n[templates]\n')
            conf.flush()
            saida = subprocess.run(args + ['-c', conf.name, '--dry-run', '--json', 'hex', '-q'],
                                   capture_output=True, text=True, timeout=20).stdout
        c = {k: v['dark']['color'].upper() for k, v in json.loads(saida)['colors'].items()}
        return c['primary'], c['on_primary'], c['primary_container'], c['on_primary_container']
    except (OSError, ValueError, KeyError, TypeError, subprocess.TimeoutExpired):
        return None


def definir_login(fundo=None, padrao=False):
    """Grava o papel de parede e as cores do login (pede a senha de administrador). As cores vêm do papel da tela
    de entrar (cores_do_login); sem o matugen, da cor de destaque do tema."""
    cores = cores_do_login(None if padrao else fundo)
    cmd = ['pkexec', '/usr/libexec/lavyn-login-aparencia']
    if cores:
        cmd += ['--cor', cores[0], '--sobre', cores[1], '--cont', cores[2], '--sobre-cont', cores[3]]
    else:
        cmd += ['--cor', cor_do_tema()]
    if padrao:
        cmd.append('--fundo-padrao')
    elif fundo:
        cmd += ['--fundo', str(fundo)]
    r = subprocess.run(cmd, capture_output=True, text=True)
    if r.returncode != 0:
        raise RuntimeError(r.stderr.strip() or 'cancelado')


def papel_atual():
    f = gs('org.gnome.desktop.background')
    return unquote(urlparse(f.get_string('picture-uri')).path) if f else ''


# ───────── sessão (GNOME antigo ou Shell novo sobre o KWin) ─────────
# A 0.1.52 sai sem GNOME (sem gnome-session-quit nem gnome-control-center): estes caminhos funcionam nas duas sessões.

def sessao_gnome():
    """True na sessão GNOME; False no Shell novo do Lavyn (XDG_CURRENT_DESKTOP=Lavyn, sem GNOME)."""
    return 'GNOME' in os.environ.get('XDG_CURRENT_DESKTOP', '').upper().split(':')


def encerrar(acao):
    """acao: 'sair', 'reiniciar' ou 'desligar'. Com gnome-session-quit, a janela do sistema pergunta antes; sem ele,
    a tela de encerrar do Shell novo; sem ela, direto pelo logind. Devolve False se nada pôde ser chamado."""
    quit_ = {'sair': '--logout', 'reiniciar': '--reboot', 'desligar': '--power-off'}[acao]
    encerrar_py = '/usr/lib/lavyn/shell/encerrar.py'
    if shutil.which('gnome-session-quit'):
        cmd = ['gnome-session-quit', quit_]
    elif os.path.exists(encerrar_py):
        cmd = ['python3', encerrar_py, '--abrir']     # o arquivo não tem permissão de execução
    elif acao == 'sair':
        cmd = ['loginctl', 'terminate-session', os.environ.get('XDG_SESSION_ID', '')]
    else:
        cmd = ['systemctl', 'reboot' if acao == 'reiniciar' else 'poweroff']
    try:
        proc = subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
    except OSError:
        return False
    if cmd[:2] == ['python3', encerrar_py]:
        threading.Thread(target=_conferir_encerrar, args=(proc,), daemon=True).start()
    return True


def _conferir_encerrar(proc):
    """ligou e saiu com erro: a tela não apareceu, e a pessoa fica sabendo (numa linha à parte, sem travar o programa)"""
    if proc.wait() <= 0:                                  # 0 ou encerrado por sinal (a sessão saindo)
        return
    try:
        Gio.bus_get_sync(Gio.BusType.SESSION).call_sync(
            'org.freedesktop.Notifications', '/org/freedesktop/Notifications', 'org.freedesktop.Notifications',
            'Notify', GLib.Variant('(susssasa{sv}i)', ('Lavyn', 0, 'system-shutdown-symbolic',
                                                      'Não deu para abrir a tela de encerrar',
                                                      'Nada foi feito; tente de novo.', [], {}, -1)),
            None, Gio.DBusCallFlags.NONE, 5000, None)
    except GLib.Error:
        pass


def abrir_contas_online(provedor=None):
    """Configurações › Contas do Lavyn (nossa página, sem o GNOME). `provedor` fica para compatibilidade: a página
    mostra Google, Microsoft e outro e-mail na mesma tela."""
    for cmd in (['lavyn-matiz', '--pagina', 'contas'], ['/usr/bin/lavyn-matiz', '--pagina', 'contas']):
        if shutil.which(cmd[0]):
            try:
                subprocess.Popen(cmd, stdout=subprocess.DEVNULL, stderr=subprocess.DEVNULL, start_new_session=True)
                return True
            except OSError:
                continue
    return False
