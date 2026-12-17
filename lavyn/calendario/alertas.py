"""Alertas de fenômenos climáticos no Calendário (pedido do criador, 30/11/2026).

Fonte oficial e livre: avisos meteorológicos do INMET (os mesmos de alertas2.inmet.gov.br), lidos direto pelo PC
em https://apiprevmet3.inmet.gov.br/avisos/ativos — sem servidor do Lavyn e sem mandar nada da pessoa (a lista é a
do Brasil inteiro; o filtro pela cidade é feito aqui, com as coordenadas da cidade do tempo).
Defesa Civil (IDAP/Interface de Divulgação de Alertas Públicos): sem fonte pública aberta conferida; fica pendente.

Guarda a lista por 30 minutos em ~/.cache/lavyn/calendario/alertas.json. Sem internet: usa o que estiver guardado
(até 12 horas) ou não mostra nada. Testes: LAVYN_CALENDARIO_ALERTAS_TESTE=exemplo (ou caminho de um .json no
formato do INMET) injeta alertas de exemplo.
"""
import ast
import json
import os
import time
import urllib.request
from datetime import datetime

from gi.repository import GLib

CACHE = os.path.join(GLib.get_user_cache_dir(), 'lavyn', 'calendario', 'alertas.json')
URL = 'https://apiprevmet3.inmet.gov.br/avisos/ativos'
FONTE = 'INMET · Avisos meteorológicos'
LINK = 'https://alertas2.inmet.gov.br/{}'

# severidade do INMET → (nível, nome curto, cor do INMET)
NIVEIS = {'Perigo Potencial': (1, 'Perigo potencial', '#F5C400'),
          'Perigo': (2, 'Perigo', '#F08A00'),
          'Grande Perigo': (3, 'Grande perigo', '#D32F2F')}

EXEMPLO = [{
    'id_aviso': '0', 'descricao': 'Chuvas Intensas', 'severidade': 'Grande Perigo',
    'inicio': '2026-11-30 10:00', 'fim': '2026-12-01 10:00',
    'poligono': '', 'municipios': '', 'estados': '', 'qualquer': True,
    'riscos': "['Chuva superior a 60 mm/h ou maior que 100 mm/dia, ventos superiores a 100 km/h. Grande risco de "
              "alagamentos, deslizamentos e transbordamento de rios.']",
    'instrucoes': "['Evite áreas alagadas e encostas.', 'Desligue aparelhos elétricos e o quadro de energia.', "
                  "'Em emergência ligue para a Defesa Civil (199) e o Corpo de Bombeiros (193).']",
}, {
    'id_aviso': '1', 'descricao': 'Onda de Calor', 'severidade': 'Perigo Potencial',
    'inicio': '2026-11-30 00:00', 'fim': '2026-12-02 23:59',
    'poligono': '', 'municipios': '', 'estados': '', 'qualquer': True,
    'riscos': "['Temperatura 5 ºC acima da média por um período de 2 a 3 dias. Baixo risco à saúde.']",
    'instrucoes': "['Beba bastante água.', 'Evite o sol entre 10 h e 16 h.']",
}]


def _lista(txt):
    """o INMET manda riscos/instruções como texto de lista do Python ("['a', 'b']")"""
    if isinstance(txt, list):
        return [str(x).strip() for x in txt if str(x).strip()]
    try:
        v = ast.literal_eval(txt or '[]')
        return [str(x).strip() for x in (v if isinstance(v, (list, tuple)) else [v]) if str(x).strip()]
    except (ValueError, SyntaxError):
        return [txt.strip()] if txt and txt.strip() and txt != 'None' else []


def _dentro(lon, lat, anel):
    dentro = False
    j = len(anel) - 1
    for i in range(len(anel)):
        xi, yi = anel[i][0], anel[i][1]
        xj, yj = anel[j][0], anel[j][1]
        if (yi > lat) != (yj > lat) and lon < (xj - xi) * (lat - yi) / ((yj - yi) or 1e-12) + xi:
            dentro = not dentro
        j = i
    return dentro


def _cobre(aviso, nome, lat, lon):
    if aviso.get('qualquer'):
        return True
    try:
        g = json.loads(aviso.get('poligono') or '{}')
        polis = {'Polygon': [g.get('coordinates')], 'MultiPolygon': g.get('coordinates')}.get(g.get('type')) or []
        for p in polis:
            if p and _dentro(lon, lat, p[0]) and not any(_dentro(lon, lat, b) for b in p[1:]):
                return True
    except (ValueError, KeyError, TypeError, IndexError):
        pass
    cid = nome.split(',')[0].strip().lower()
    return bool(cid) and any(m.split(' - ')[0].strip().lower() == cid
                             for m in (aviso.get('municipios') or '').split(','))


def _baixar():
    req = urllib.request.Request(URL, headers={'User-Agent': 'LavynCalendario/1.0 (lavyn-os)'})
    with urllib.request.urlopen(req, timeout=12) as r:
        d = json.loads(r.read().decode())
    return (d.get('hoje') or []) + (d.get('futuro') or [])


def _todos():
    teste = os.environ.get('LAVYN_CALENDARIO_ALERTAS_TESTE')
    if teste:
        if teste == 'exemplo':
            return EXEMPLO
        try:
            with open(teste, encoding='utf-8') as f:
                d = json.load(f)
            return d if isinstance(d, list) else (d.get('hoje') or []) + (d.get('futuro') or [])
        except (OSError, ValueError):
            return []
    guardado = None
    try:
        with open(CACHE, encoding='utf-8') as f:
            guardado = json.load(f)
        if time.time() - guardado.get('quando', 0) < 1800:
            return guardado['avisos']
    except (OSError, ValueError, KeyError, AttributeError):
        guardado = None
    try:
        avisos = _baixar()
    except Exception:  # noqa: BLE001  — sem internet ou fonte fora do ar: não quebra nada
        if guardado and time.time() - guardado.get('quando', 0) < 12 * 3600:
            return guardado.get('avisos', [])
        return []
    try:
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        leve = [{k: v for k, v in a.items() if k not in ('icone', 'geocodes')} for a in avisos]
        with open(CACHE, 'w', encoding='utf-8') as f:
            json.dump({'quando': time.time(), 'avisos': leve}, f, ensure_ascii=False)
    except OSError:
        pass
    return avisos


def _data(txt):
    try:
        return datetime.strptime(txt, '%Y-%m-%d %H:%M')
    except (TypeError, ValueError):
        return None


def para(cidade):
    """alertas ativos ou futuros que cobrem a cidade (nome, lat, lon), do mais grave para o menos grave:
    [{fenomeno, nivel 1-3, severidade, cor, inicio, fim (datetime), area, riscos [..], instrucoes [..], link}]"""
    if not cidade:
        return []
    nome, lat, lon = cidade
    agora = datetime.now()
    saida, vistos = [], set()
    try:
        for a in _todos():
            if str(a.get('encerrado')) == 'True' or not _cobre(a, nome, lat, lon):
                continue
            ini, fim = _data(a.get('inicio')), _data(a.get('fim'))
            if fim and fim < agora:
                continue
            chave = (a.get('id_aviso'), a.get('inicio'))
            if chave in vistos:
                continue
            vistos.add(chave)
            nivel, sev, cor = NIVEIS.get(a.get('severidade'), (1, a.get('severidade') or 'Aviso', '#F5C400'))
            estados = [e for e in (a.get('estados') or '').split(',') if e]
            area = ', '.join(estados[:4]) + (f' e mais {len(estados) - 4}' if len(estados) > 4 else '')
            saida.append({'fenomeno': a.get('descricao') or 'Aviso meteorológico', 'nivel': nivel, 'severidade': sev,
                          'cor': cor, 'inicio': ini, 'fim': fim,
                          'area': f'{nome.split(",")[0]} e região' + (f' ({area})' if area else ''),
                          'riscos': _lista(a.get('riscos')), 'instrucoes': _lista(a.get('instrucoes')),
                          'link': LINK.format(a.get('id_aviso')) if a.get('id_aviso') not in (None, '0', '1')
                          or not a.get('qualquer') else 'https://alertas2.inmet.gov.br/'})
    except Exception:  # noqa: BLE001
        return []
    return sorted(saida, key=lambda x: (-x['nivel'], x['inicio'] or agora))
