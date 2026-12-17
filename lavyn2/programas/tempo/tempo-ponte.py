#!/usr/bin/python3
# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
"""O Tempo do 2.0 usa o MESMO motor do 1.0 (calendario/tempo.py: MET Norway CC BY 4.0, a cidade do relógio da barra,
da Iryn e do Calendário, o mesmo cache), sem mudar uma linha dele. Esta ponte só faz o pedido.
Uso: tempo-ponte.py COMANDO, com os argumentos em JSON na entrada. Comandos: previsao (com sensação, sol e alertas do INMET), procurar, procurar_fora, escolher, salvas, esquecer, chuva, radar
"""
import json
import os
import sys

BASE = os.environ.get('LAVYN_APPS', '/usr/lib/lavyn')
sys.path[:0] = [os.path.join(BASE, 'calendario'), BASE]
# fora do Lavyn OS (pacote do repositório lavyn-os/apt) as partes do Calendário ficam em /usr/lib/lavyn2/py
sys.path += ['/usr/lib/lavyn2/py/calendario', '/usr/lib/lavyn2/py']
import tempo  # noqa: E402


def _erro_pt(e):
    """o erro na tela sempre em português (o criador não lê inglês); o técnico original fica no registro"""
    import errno as _en
    import subprocess as _sp
    print(f'[erro] {type(e).__name__}: {e}', file=sys.stderr, flush=True)
    if isinstance(e, PermissionError):
        return 'Sem permissão para isso.'
    if isinstance(e, FileNotFoundError):
        return 'O arquivo ou a pasta não existe mais.'
    if isinstance(e, (TimeoutError, _sp.TimeoutExpired)):
        return 'Demorou demais e foi interrompido.'
    if isinstance(e, ConnectionError) or getattr(e, 'errno', None) in (_en.ENETUNREACH, _en.EHOSTUNREACH):
        return 'Sem conexão com a internet ou com o serviço.'
    if getattr(e, 'errno', None) == _en.ENOSPC:
        return 'O disco está cheio.'
    msg = getattr(e, 'message', None) or str(e)
    if msg and (any(c in msg for c in 'ãõçáéíóúâêô') or msg.lower().startswith(('não ', 'sem '))):
        return msg
    return 'Não deu certo; os detalhes ficaram no registro.'


def _lugar(c):
    return {'nome': c.nome, 'uf': c.uf, 'lat': c.lat, 'lon': c.lon}


def sensacao(t, umidade, vento_ms):
    """a sensação térmica (temperatura aparente de Steadman, a do serviço australiano: junta umidade e vento)"""
    import math
    if t is None:
        return None
    if umidade is None or vento_ms is None:
        return t
    e = umidade / 100 * 6.105 * math.exp(17.27 * t / (237.7 + t))
    return t + 0.33 * e - 0.70 * vento_ms - 4.00


def sol(lat, lon, dia=None):
    """(nascer, pôr) do sol em "HH:MM" no fuso deste PC (equação do nascer do sol); None no dia polar/noite polar"""
    import math
    from datetime import date as _d, datetime as _dt, timezone as _tz
    dia = dia or _d.today()
    n = dia.toordinal() - _d(2000, 1, 1).toordinal() + 0.0008
    j = n - lon / 360
    m = math.radians((357.5291 + 0.98560028 * j) % 360)
    c = 1.9148 * math.sin(m) + 0.02 * math.sin(2 * m) + 0.0003 * math.sin(3 * m)
    lam = math.radians((math.degrees(m) + c + 180 + 102.9372) % 360)
    transito = 2451545.0 + j + 0.0053 * math.sin(m) - 0.0069 * math.sin(2 * lam)
    dec = math.asin(math.sin(lam) * math.sin(math.radians(23.4397)))
    cos_w = ((math.sin(math.radians(-0.833)) - math.sin(math.radians(lat)) * math.sin(dec))
             / (math.cos(math.radians(lat)) * math.cos(dec)))
    if not -1 <= cos_w <= 1:
        return None, None
    w = math.degrees(math.acos(cos_w)) / 360

    def hora(jd):
        return _dt.fromtimestamp((jd - 2440587.5) * 86400, _tz.utc).astimezone().strftime('%H:%M')
    return hora(transito - w), hora(transito + w)


def _alertas(c):
    """os avisos do INMET para a cidade (o mesmo motor do Calendário); sem internet, nenhum"""
    try:
        import alertas
        return [{'fenomeno': x.get('fenomeno', ''), 'nivel': x.get('nivel', 0), 'severidade': x.get('severidade', ''),
                 'riscos': ' '.join(x.get('riscos') or []),
                 'inicio': x['inicio'].isoformat(timespec='minutes') if x.get('inicio') else None,
                 'fim': x['fim'].isoformat(timespec='minutes') if x.get('fim') else None}
                for x in alertas.para(c)]
    except Exception as e:  # noqa: BLE001 — os alertas não derrubam a previsão
        print(f'[alertas] {type(e).__name__}: {e}', file=sys.stderr)
        return []


def previsao(_a):
    d = tempo.previsao()
    if not d:
        return {'semCidade': tempo.cidade() is None, 'erro': '' if tempo.cidade() is None else 'Sem internet agora.'}
    ag = d.get('agora') or {}
    ceu = tempo.ceu(ag.get('simbolo'))
    dias = []
    for k in sorted(d['dias']):
        v = d['dias'][k]
        c = tempo.ceu(v.get('simbolo'))
        dias.append({'data': k, 'min': v.get('min'), 'max': v.get('max'), 'chuva': round(v.get('chuva_mm') or 0, 1),
                     'ceu': c[0], 'icone': c[1]})
    horas = [{'hora': h['hora'], 'temp': h.get('temp'), 'icone': tempo.ceu(h.get('simbolo'))[1]} for h in d.get('horas', [])]
    c = tempo.cidade()
    nascer, por = sol(c[1], c[2]) if c else (None, None)
    return {'cidade': d['cidade'], 'quando': d.get('quando', 0), 'temp': ag.get('temp'), 'ceu': ceu[0], 'icone': ceu[1],
            'umidade': ag.get('umidade'), 'vento': ag.get('vento'), 'dias': dias, 'horas': horas, 'fonte': tempo.FONTE,
            'sensacao': sensacao(ag.get('temp'), ag.get('umidade'), ag.get('vento')), 'nascer': nascer, 'por': por,
            'alertas': _alertas(c) if c else []}


def procurar(a):
    return {'lugares': [_lugar(c) for c in tempo.procurar(a.get('termo', ''))]}


def procurar_fora(a):
    return {'lugares': [_lugar(c) for c in tempo.procurar_fora(a.get('termo', ''))]}


def escolher(a):
    import math
    nome = str(a.get('nome', '')).strip()[:120]
    try:
        lat, lon = float(a['lat']), float(a['lon'])
    except (KeyError, TypeError, ValueError):
        return {'erro': 'Lugar inválido.'}
    # só um lugar que existe: latitude de -90 a 90, longitude de -180 a 180, e um nome
    if not nome or not (math.isfinite(lat) and math.isfinite(lon)) or not (-90 <= lat <= 90 and -180 <= lon <= 180):
        return {'erro': 'Lugar inválido.'}
    uf = str(a.get('uf', ''))[:60]
    tempo.escolher_cidade(tempo.Lugar(nome, uf, lat, lon))
    _guardar_salvas([{'nome': nome, 'uf': uf, 'lat': lat, 'lon': lon}]
                    + [x for x in _ler_salvas() if (x.get('nome'), x.get('uf')) != (nome, uf)])
    return {'ok': True}


# as cidades salvas (casa, trabalho, família): as últimas 8 escolhidas, só neste PC, para trocar com um clique
def _arq_salvas():
    base = os.environ.get('XDG_CONFIG_HOME') or os.path.expanduser('~/.config')
    return os.path.join(base, 'lavyn', 'tempo-cidades-salvas.json')


def _ler_salvas():
    try:
        with open(_arq_salvas(), encoding='utf-8') as f:
            v = json.load(f)
        return [x for x in v if isinstance(x, dict) and x.get('nome')][:8] if isinstance(v, list) else []
    except (OSError, ValueError):
        return []


def _guardar_salvas(lista):
    arq = _arq_salvas()
    os.makedirs(os.path.dirname(arq), exist_ok=True)
    tmp = arq + '.tmp'
    with open(tmp, 'w', encoding='utf-8') as f:
        json.dump(lista[:8], f, ensure_ascii=False)
    os.replace(tmp, arq)


def salvas(_a):
    return {'lugares': _ler_salvas()}


def esquecer(a):
    _guardar_salvas([x for x in _ler_salvas() if (x.get('nome'), x.get('uf')) != (a.get('nome'), a.get('uf', ''))])
    return {'lugares': _ler_salvas()}


# ───────── chuva nos próximos minutos (Open-Meteo, minutely_15, grátis e sem chave) e radar (RainViewer) ─────────
def _baixar_bytes(url, agente='Lavyn-Tempo/2.0 (lavyn-os)'):
    import urllib.request
    req = urllib.request.Request(url, headers={'User-Agent': agente})
    with urllib.request.urlopen(req, timeout=10) as r:
        return r.read()


def _pasta_cache(*sub):
    base = os.environ.get('XDG_CACHE_HOME') or os.path.expanduser('~/.cache')
    d = os.path.join(base, 'lavyn', 'tempo', *sub)
    os.makedirs(d, exist_ok=True)
    return d


def chuva(_a):
    """"vai chover em X min": a precipitação de 15 em 15 min das próximas 2 horas (Open-Meteo, CC BY 4.0)"""
    c = tempo.cidade()
    if not c:
        return {'aviso': ''}
    from datetime import datetime as _dt
    url = ('https://api.open-meteo.com/v1/forecast?latitude=%.4f&longitude=%.4f&minutely_15=precipitation'
           '&forecast_minutely_15=8&timezone=auto' % (c[1], c[2]))
    d = json.loads(_baixar_bytes(url))
    m = d.get('minutely_15') or {}
    horas, mm = m.get('time') or [], m.get('precipitation') or []
    agora = _dt.now()
    chove_ja = bool(mm) and (mm[0] or 0) >= 0.1
    for t, v in zip(horas, mm):
        if (v or 0) < 0.1:
            continue
        falta = max(0, int((_dt.fromisoformat(t) - agora).total_seconds() // 60))
        if chove_ja and falta <= 15:
            return {'aviso': 'Chovendo agora', 'minutos': 0, 'fonte': 'Open-Meteo'}
        return {'aviso': 'Vai chover em %d min' % falta if falta > 0 else 'Chuva começando', 'minutos': falta,
                'fonte': 'Open-Meteo'}
    return {'aviso': '', 'fonte': 'Open-Meteo'}


def _ladrilho(lat, lon, z):
    import math
    n = 2 ** z
    x = (lon + 180) / 360 * n
    y = (1 - math.asinh(math.tan(math.radians(lat))) / math.pi) / 2 * n
    return int(x), int(y)


def radar(_a):
    """o radar de chuva das últimas 2 horas: um ladrilho do mapa (OpenStreetMap) com os quadros do RainViewer por cima,
    guardados em cache; a tela passa os quadros em sequência"""
    c = tempo.cidade()
    if not c:
        return {'quadros': []}
    z = 6
    x, y = _ladrilho(c[1], c[2], z)
    pasta = _pasta_cache('radar')
    base = os.path.join(pasta, 'mapa-%d-%d-%d.png' % (z, x, y))
    if not os.path.exists(base):
        dados = _baixar_bytes('https://tile.openstreetmap.org/%d/%d/%d.png' % (z, x, y))
        with open(base + '.tmp', 'wb') as f:
            f.write(dados)
        os.replace(base + '.tmp', base)
    info = json.loads(_baixar_bytes('https://api.rainviewer.com/public/weather-maps.json'))
    host = info.get('host', 'https://tilecache.rainviewer.com')
    quadros = []
    from datetime import datetime as _dt
    for q in ((info.get('radar') or {}).get('past') or [])[-8:]:
        arq = os.path.join(pasta, 'chuva-%s-%d-%d-%d.png' % (q['time'], z, x, y))
        if not os.path.exists(arq):
            dados = _baixar_bytes('%s%s/256/%d/%d/%d/2/1_1.png' % (host, q['path'], z, x, y))
            with open(arq + '.tmp', 'wb') as f:
                f.write(dados)
            os.replace(arq + '.tmp', arq)
        quadros.append({'arquivo': arq, 'hora': _dt.fromtimestamp(q['time']).strftime('%H:%M')})
    # some com os quadros velhos (mais de 3 horas)
    vivos = {os.path.basename(q['arquivo']) for q in quadros}
    for f in os.listdir(pasta):
        if f.startswith('chuva-') and f not in vivos:
            try:
                os.remove(os.path.join(pasta, f))
            except OSError:
                pass
    return {'mapa': base, 'quadros': quadros, 'fonte': 'RainViewer · © OpenStreetMap'}


COMANDOS = {f.__name__: f for f in (previsao, procurar, procurar_fora, escolher, salvas, esquecer, chuva, radar)}

if __name__ == '__main__':
    try:
        r = COMANDOS[sys.argv[1]](json.loads(sys.stdin.read() or '{}'))
    except Exception as e:  # noqa: BLE001 — o erro vira aviso na tela
        r = {'erro': _erro_pt(e)}
    print(json.dumps(r, ensure_ascii=False))
