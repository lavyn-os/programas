# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
"""Tempo e temperatura juntos no Calendário (criador, 26/11/2026: "no calendário coloca o tempo e temperatura juntos").

Previsão livre do MET Norway (CC BY 4.0, sem cadastro, a mesma da Iryn). A cidade é a mesma do relógio da barra
(org.gnome.shell.weather); o Calendário também escolhe a cidade (substitui o app Clima do GNOME).
Guarda a previsão por 1 hora em ~/.cache/lavyn/calendario/tempo.json.
"""
import json
import math
import os
import time
import urllib.request
from datetime import datetime

from gi.repository import Gio, GLib

CACHE = os.path.join(GLib.get_user_cache_dir(), 'lavyn', 'calendario', 'tempo.json')
FONTE = 'MET Norway · CC BY 4.0'

CEU = {'clearsky': ('Céu limpo', 'weather-clear-symbolic', '☀'), 'fair': ('Poucas nuvens', 'weather-few-clouds-symbolic', '🌤'),
       'partlycloudy': ('Parcialmente nublado', 'weather-few-clouds-symbolic', '⛅'),
       'cloudy': ('Nublado', 'weather-overcast-symbolic', '☁'), 'fog': ('Neblina', 'weather-fog-symbolic', '🌫'),
       'lightrain': ('Chuva fraca', 'weather-showers-scattered-symbolic', '🌦'),
       'heavyrain': ('Chuva forte', 'weather-showers-symbolic', '🌧'),
       'rainshowers': ('Pancadas de chuva', 'weather-showers-scattered-symbolic', '🌦'),
       'rain': ('Chuva', 'weather-showers-symbolic', '🌧'), 'thunder': ('Trovoadas', 'weather-storm-symbolic', '⛈'),
       'snow': ('Neve', 'weather-snow-symbolic', '❄')}


def ceu(simbolo):
    base = (simbolo or '').split('_')[0]
    for k in sorted(CEU, key=len, reverse=True):
        if k in base:
            return CEU[k]
    return ('Tempo', 'weather-overcast-symbolic', '☁')


# a cidade também fica num arquivo do Lavyn: o Shell novo (sem GNOME) não tem o esquema org.gnome.shell.weather.
# A Iryn (iryn/cerebro.py) lê o mesmo arquivo.
ARQ_CIDADE = os.path.join(GLib.get_user_config_dir(), 'lavyn-tempo', 'cidade.json')


def _esquema(nome):
    fonte = Gio.SettingsSchemaSource.get_default()
    return Gio.Settings.new(nome) if fonte and fonte.lookup(nome, True) else None


def cidade():
    """(nome, lat, lon) da cidade do relógio; None se ainda não escolheram"""
    try:
        s = _esquema('org.gnome.shell.weather')
        for v in (s.get_value('locations').unpack() if s else []):
            dados = v.unpack() if hasattr(v, 'unpack') else v
            loc = dados[1] if isinstance(dados, tuple) and len(dados) > 1 else dados
            nome, coords = loc[0], loc[3]
            if coords:
                lat, lon = coords[0]
                return nome, math.degrees(lat), math.degrees(lon)
    except Exception:  # noqa: BLE001
        pass
    try:
        with open(ARQ_CIDADE, encoding='utf-8') as f:
            d = json.load(f)
        return d['nome'], float(d['lat']), float(d['lon'])
    except (OSError, ValueError, KeyError, TypeError):
        return None


CIDADES_BR = '/usr/share/lavyn/cidades/br.tsv'
_cidades = []


class Lugar:
    """uma cidade: nome, estado (ou país) e coordenadas"""
    __slots__ = ('nome', 'uf', 'lat', 'lon')

    def __init__(self, nome, uf, lat, lon):
        self.nome, self.uf, self.lat, self.lon = nome, uf, lat, lon


def sem_acento(t):
    import unicodedata
    return ''.join(c for c in unicodedata.normalize('NFD', t.lower().replace("'", ' ').replace('-', ' '))
                   if unicodedata.category(c) != 'Mn')


def cidades_do_brasil():
    """TODOS os municípios (IBGE), guardados no sistema: [Lugar]. A lista do GNOME só tinha as cidades com estação de
    medição e faltava a maioria (criador, 30/11/2026: cidades do interior não apareciam)"""
    if not _cidades:
        arq = CIDADES_BR
        if not os.path.exists(arq):                      # rodando da pasta do projeto
            arq = os.path.join(os.path.dirname(os.path.abspath(__file__)), '../../../share/lavyn/cidades/br.tsv')
        try:
            with open(arq, encoding='utf-8') as f:
                for ln in f:
                    if not ln.startswith('#'):
                        n, u, la, lo = ln.rstrip('\n').split('\t')
                        _cidades.append(Lugar(n, u, float(la), float(lo)))
        except (OSError, ValueError):
            pass
    return _cidades


def procurar(termo, quantas=12):
    """"recife", "Recife PE", "sao jose dos campos": sem acento, começo do nome primeiro; a última palavra pode
    ser a sigla do estado"""
    t = ' '.join(sem_acento(termo).replace(',', ' ').split())
    if len(t) < 2:
        return []
    partes = t.rsplit(' ', 1)
    pedidos = [(t, '')]
    if len(partes) == 2 and len(partes[1]) == 2:
        pedidos.append((partes[0], partes[1].upper()))
    achou = []
    for c in cidades_do_brasil():
        n = sem_acento(c.nome)
        for alvo, pede in pedidos:
            if pede and c.uf != pede:
                continue
            nota = 0 if n == alvo else 1 if n.startswith(alvo) else 2 if ' ' + alvo in n else None
            if nota is not None:
                achou.append((nota, len(n), n, c.uf, c))
                break
    return [x[-1] for x in sorted(achou, key=lambda x: x[:4])[:quantas]]


def procurar_fora(termo):
    """cidades de outros países, pela busca aberta do Open-Meteo (GeoNames, CC BY 4.0). Só quando a pessoa pede: envia
    apenas o nome digitado"""
    import urllib.parse
    d = _baixar('https://geocoding-api.open-meteo.com/v1/search?' + urllib.parse.urlencode(
        {'name': termo, 'count': 10, 'language': 'pt', 'format': 'json'}))
    return [Lugar(r['name'], ', '.join(x for x in (r.get('admin1'), r.get('country')) if x), r['latitude'],
                  r['longitude']) for r in d.get('results', [])]


def cidade_mais_perto(lat, lon):
    """(Lugar, km) do município brasileiro mais perto, ou (None, 0)"""
    k = math.cos(math.radians(lat))
    perto = min(cidades_do_brasil(), key=lambda c: (c.lat - lat) ** 2 + ((c.lon - lon) * k) ** 2, default=None)
    if perto is None:
        return None, 0
    return perto, 111.2 * math.hypot(perto.lat - lat, (perto.lon - lon) * k)


def escolher_cidade(lugar):
    """grava a cidade para o relógio da barra, a Iryn e este Calendário (como o app Clima do GNOME fazia)"""
    try:
        os.makedirs(os.path.dirname(ARQ_CIDADE), exist_ok=True)
        with open(ARQ_CIDADE, 'w', encoding='utf-8') as f:
            json.dump({'nome': lugar.nome, 'uf': lugar.uf, 'lat': lugar.lat, 'lon': lugar.lon}, f, ensure_ascii=False)
    except OSError:
        pass
    v = None
    try:                                                 # sessão do GNOME: o relógio dela usa o formato da libgweather
        import gi
        gi.require_version('GWeather', '4.0')
        from gi.repository import GWeather
        v = GLib.Variant('av', [GWeather.Location.new_detached(lugar.nome, None, lugar.lat, lugar.lon).serialize()])
    except Exception:  # noqa: BLE001
        pass
    for esquema in ('org.gnome.shell.weather', 'org.gnome.Weather') if v is not None else ():
        try:
            if Gio.SettingsSchemaSource.get_default().lookup(esquema, True):
                s = Gio.Settings.new(esquema)
                s.set_value('locations', v)
                if esquema == 'org.gnome.shell.weather' and 'automatic-location' in s.list_keys():
                    s.set_boolean('automatic-location', False)
        except Exception:  # noqa: BLE001
            pass
    Gio.Settings.sync()
    try:
        os.remove(CACHE)
    except OSError:
        pass


def _baixar(url):
    req = urllib.request.Request(url, headers={'User-Agent': 'LavynCalendario/1.0 (lavyn-os)'})
    with urllib.request.urlopen(req, timeout=10) as r:
        return json.loads(r.read().decode())


def previsao():
    """{'cidade': nome, 'agora': {...}, 'dias': {'AAAA-MM-DD': {min, max, simbolo, chuva_mm}},
    'horas': [{hora, temp, simbolo}] (as próximas 12 horas, para o cartão de clima do Shell)}; None sem cidade/rede"""
    c = cidade()
    if not c:
        return None
    nome, lat, lon = c
    try:
        with open(CACHE) as f:
            d = json.load(f)
        if d.get('cidade') == nome and time.time() - d.get('quando', 0) < 3600 and 'horas' in d:
            return d
    except (OSError, ValueError):
        pass
    try:
        bruto = _baixar(f'https://api.met.no/weatherapi/locationforecast/2.0/compact?lat={lat:.3f}&lon={lon:.3f}')
    except Exception:  # noqa: BLE001
        return None
    dias, agora, horas = {}, None, []
    for p in bruto['properties']['timeseries']:
        t = datetime.fromisoformat(p['time'].replace('Z', '+00:00')).astimezone()
        det = p['data']['instant']['details']
        n = p['data'].get('next_1_hours') or p['data'].get('next_6_hours') or {}
        simb = n.get('summary', {}).get('symbol_code')
        if agora is None:
            agora = {'temp': det.get('air_temperature'), 'simbolo': simb, 'umidade': det.get('relative_humidity'),
                     'vento': det.get('wind_speed')}
        if len(horas) < 12 and p['data'].get('next_1_hours'):
            horas.append({'hora': t.strftime('%H'), 'temp': det.get('air_temperature'), 'simbolo': simb})
        dia = dias.setdefault(t.date().isoformat(), {'temps': [], 'simbolo': None, 'chuva_mm': 0.0})
        dia['temps'].append(det.get('air_temperature'))
        dia['chuva_mm'] += (n.get('details', {}) or {}).get('precipitation_amount', 0) or 0
        if 12 <= t.hour <= 15 and not dia['simbolo']:
            dia['simbolo'] = simb
        elif not dia['simbolo'] and simb and t.hour >= 9:
            dia['simbolo'] = simb
    for v in dias.values():
        ts = [x for x in v.pop('temps') if x is not None]
        v['min'], v['max'] = (round(min(ts)), round(max(ts))) if ts else (None, None)
    d = {'cidade': nome, 'quando': time.time(), 'agora': agora, 'dias': dias, 'horas': horas}
    try:
        os.makedirs(os.path.dirname(CACHE), exist_ok=True)
        with open(CACHE, 'w') as f:
            json.dump(d, f)
    except OSError:
        pass
    return d
