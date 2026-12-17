#!/usr/bin/python3
# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
"""O Calendário do 2.0 usa os MESMOS motores do 1.0, sem mudar uma linha deles: calendario/agenda.py (a agenda do
sistema, evolution-data-server, com as contas Google/Microsoft/CalDAV; sem ela, o eventos.json deste PC; os contatos),
calendario/tempo.py (MET Norway, a cidade da barra e da Iryn) e calendario/alertas.py (avisos do INMET).
Esta ponte só faz o pedido e devolve JSON. As datas vão e voltam como texto ISO ("2026-12-02T15:00:00").
Uso: calendario-ponte.py COMANDO, com os argumentos em JSON na entrada.
Comandos: eventos, criar, apagar, editar, contatos, cidade, tempo, procurar, procurar_fora, escolher, contas_online
"""
import json
import os
import sys
from datetime import date, datetime, timedelta

BASE = os.environ.get('LAVYN_APPS', '/usr/lib/lavyn')
sys.path[:0] = [os.path.join(BASE, 'calendario'), BASE]
# fora do Lavyn OS (pacote do repositório lavyn-os/apt) as partes do Calendário ficam em /usr/lib/lavyn2/py
sys.path += ['/usr/lib/lavyn2/py/calendario', '/usr/lib/lavyn2/py']
import agenda as ag  # noqa: E402
import alertas as al  # noqa: E402
import tempo as tp  # noqa: E402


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


def _iso(dt):
    return dt.isoformat(timespec='seconds') if dt else None


def _evento(e):
    return {**e, 'inicio': _iso(e['inicio']), 'fim': _iso(e['fim'])}


# repetir: '' (não repete), 'DAILY', 'WEEKLY', 'MONTHLY' ou 'YEARLY' (o FREQ do iCalendar)
# aviso: minutos antes (0 = na hora); None/ausente = sem aviso
FREQS = ('DAILY', 'WEEKLY', 'MONTHLY', 'YEARLY')
# regras com mais detalhe (o RRULE sem o "FREQ="), as mesmas da lista do diálogo
REGRAS = FREQS + ('WEEKLY;BYDAY=MO,TU,WE,TH,FR', 'WEEKLY;INTERVAL=2', 'MONTHLY;INTERVAL=3', 'MONTHLY;BYMONTHDAY=-1')


def _regra_conhecida(rrule):
    """'FREQ=WEEKLY;INTERVAL=2' (em qualquer ordem) → a regra da lista, ou '' se não for uma das nossas"""
    partes = dict(x.split('=', 1) for x in rrule.split(';') if '=' in x)
    freq = partes.pop('FREQ', '')
    partes.pop('WKST', None)
    if partes.get('INTERVAL') == '1':
        partes.pop('INTERVAL')
    for r in REGRAS:
        f, *resto = r.split(';')
        if f == freq and dict(x.split('=', 1) for x in resto) == partes:
            return r
    return freq if freq in FREQS else ''


def _regras_do_objeto(agenda, ev):
    """lê RRULE e o primeiro VALARM do objeto guardado na agenda do sistema (o motor do 1.0 não devolve)"""
    import re
    for _f, cli, _c, nome in agenda.clientes:
        if nome != ev.get('agenda'):
            continue
        try:
            ok, comp = cli.get_object_sync(ev['uid'], None, None)
        except Exception:  # noqa: BLE001
            return '', None
        txt = comp.as_ical_string() if comp is not None else ''
        m = re.search(r'RRULE:([^\r\n]*)', txt)
        rep = _regra_conhecida(m.group(1)) if m else ''
        av = None
        t = re.search(r'TRIGGER[^:\r\n]*:-?P(?:(\d+)W)?(?:(\d+)D)?(?:T(?:(\d+)H)?(?:(\d+)M)?(?:\d+S)?)?', txt)
        if t and 'BEGIN:VALARM' in txt:
            w, d, h, mi = (int(x or 0) for x in t.groups())
            av = ((w * 7 + d) * 24 + h) * 60 + mi
        return rep, av
    return '', None


def _somar_mes(d, n):
    m = d.month - 1 + n
    a, m = d.year + m // 12, m % 12 + 1
    import calendar
    return d.replace(year=a, month=m, day=min(d.day, calendar.monthrange(a, m)[1]))


def _abrir_local(evs, ini, fim):
    """sem a agenda do sistema: as repetições do arquivo deste PC abertas entre ini e fim"""
    saida = []
    for e in evs:
        rep = e.get('repetir') or ''
        if rep not in REGRAS:
            if ini <= e['inicio'].date() <= fim:
                saida.append(e)
            continue
        dur = e['fim'] - e['inicio']
        k, x = 0, e['inicio']
        while x.date() <= fim and k < 5000:
            if x.date() >= ini and x >= e['inicio'] and not (rep.endswith('FR') and x.weekday() > 4):
                saida.append({**e, 'inicio': x, 'fim': x + dur})
            k += 1
            if rep in ('DAILY', 'WEEKLY;BYDAY=MO,TU,WE,TH,FR'):
                x = e['inicio'] + timedelta(days=k)
            elif rep == 'WEEKLY':
                x = e['inicio'] + timedelta(weeks=k)
            elif rep == 'WEEKLY;INTERVAL=2':
                x = e['inicio'] + timedelta(weeks=2 * k)
            elif rep == 'MONTHLY':
                x = _somar_mes(e['inicio'], k)
            elif rep == 'MONTHLY;INTERVAL=3':
                x = _somar_mes(e['inicio'], 3 * k)
            elif rep == 'MONTHLY;BYMONTHDAY=-1':
                import calendar
                b = _somar_mes(e['inicio'].replace(day=1), k - 1)
                x = b.replace(day=calendar.monthrange(b.year, b.month)[1])
            else:
                x = _somar_mes(e['inicio'], 12 * k)
    return sorted(saida, key=lambda e: (e['inicio'].date(), not e['dia_todo'], e['inicio']))


def eventos(a):
    """os eventos entre ini e fim (inclusive) e as agendas ligadas, com repetir e aviso de cada um"""
    agenda = ag.Agenda()
    ini, fim = date.fromisoformat(a['ini']), date.fromisoformat(a['fim'])
    if agenda.clientes:
        evs = agenda.eventos(ini, fim)
        cache = {}
        for e in evs:
            chave = (e.get('agenda'), e.get('uid'))
            if chave not in cache:
                cache[chave] = _regras_do_objeto(agenda, e)
            e['repetir'], e['aviso'] = cache[chave]
    else:
        evs = _abrir_local(agenda._ler_local(), ini, fim)
        for e in evs:
            e.setdefault('repetir', '')
            e.setdefault('aviso', None)
    return {'eventos': [_evento(e) for e in evs], 'contas': [{'nome': n, 'cor': c} for n, c in agenda.contas()]}


def _aviso_ok(v):
    try:
        v = int(v)
    except (TypeError, ValueError):
        return None
    return v if 0 <= v <= 60 * 24 * 14 else None


def criar(a):
    titulo = (a.get('titulo') or 'Compromisso').replace('\r', ' ').replace('\n', ' ')
    local = (a.get('local') or '').replace('\r', ' ').replace('\n', ' ').strip()
    inicio = datetime.fromisoformat(a['inicio'])
    dia_todo = bool(a.get('dia_todo'))
    fim = datetime.fromisoformat(a['fim']) if a.get('fim') else None
    if fim is not None and fim <= inicio:
        fim = None
    rep = a.get('repetir') if a.get('repetir') in REGRAS else ''
    aviso = _aviso_ok(a.get('aviso'))
    agenda = ag.Agenda()
    if not rep and aviso is None:
        return {'ok': bool(agenda.criar(titulo, inicio, fim, dia_todo=dia_todo, local=local))}
    fim = fim or (inicio + (timedelta(days=1) if dia_todo else timedelta(hours=1)))
    if not agenda.clientes:
        # o arquivo deste PC guarda repetir e aviso junto (o motor do 1.0 mantém as chaves a mais)
        import uuid
        evs = agenda._ler_local()
        evs.append(dict(uid=str(uuid.uuid4()), titulo=titulo, inicio=inicio, fim=fim, dia_todo=dia_todo,
                        agenda='Neste PC', cor='#6E8B3D', local=local, repetir=rep, aviso=aviso))
        agenda._gravar_local(evs)
        return {'ok': True}
    # na agenda do sistema: o mesmo evento do motor do 1.0, com RRULE e VALARM (o aviso do sistema mostra o lembrete)
    import uuid
    from gi.repository import ECal, GLib, ICalGLib
    alvo = next((c for c in agenda.clientes if c[0].get_uid() == 'system-calendar'), agenda.clientes[0])
    fmt = '%Y%m%d' if dia_todo else '%Y%m%dT%H%M%S'
    tipo = ';VALUE=DATE' if dia_todo else (f';TZID={agenda.fuso}' if agenda.zona is not None else '')
    ics = ('BEGIN:VEVENT\r\n'
           f'UID:{uuid.uuid4()}@lavyn\r\n'
           f'DTSTAMP:{datetime.utcnow().strftime("%Y%m%dT%H%M%SZ")}\r\n'
           f'DTSTART{tipo}:{inicio.strftime(fmt)}\r\n'
           f'DTEND{tipo}:{fim.strftime(fmt)}\r\n'
           f'SUMMARY:{titulo}\r\n' + (f'LOCATION:{local}\r\n' if local else '') +
           (f'RRULE:FREQ={rep}\r\n' if rep else '') +
           ('BEGIN:VALARM\r\nACTION:DISPLAY\r\n'
            f'DESCRIPTION:{titulo}\r\nTRIGGER;RELATED=START:-PT{aviso}M\r\nEND:VALARM\r\n' if aviso is not None else '') +
           'END:VEVENT\r\n')
    try:
        comp = ICalGLib.Component.new_from_string(ics)
        alvo[1].create_object_sync(comp, ECal.OperationFlags.NONE, None)
        return {'ok': True}
    except GLib.Error as e:
        print('calendário: não deu para criar o evento:', e.message, file=sys.stderr)
        return {'ok': False}


def apagar(a):
    ev = dict(a['ev'])
    for k in ('inicio', 'fim'):
        if ev.get(k):
            ev[k] = datetime.fromisoformat(ev[k])
    return {'ok': bool(ag.Agenda().apagar(ev))}


def editar(a):
    """troca título, hora, fim, local, repetir ou aviso: grava o novo primeiro e só então apaga o antigo (nada se perde
    se falhar). Num compromisso que repete, a série inteira passa a começar no dia editado."""
    novo = criar(a)
    if not novo['ok']:
        return novo
    return apagar(a)


def contatos(_a):
    return {'contatos': [{'nome': n, 'tel': t, 'mail': m, 'aniv': a.isoformat() if a else ''}
                         for n, t, m, a in ag.contatos()]}


def cidade(_a):
    c = tp.cidade()
    return {'nome': c[0] if c else ''}


def tempo(_a):
    """a previsão (com o céu de cada dia já em palavras e ícone) e os alertas do INMET para a cidade"""
    c = tp.cidade()
    prev = tp.previsao()
    saida = {'cidade': c[0] if c else '', 'fonte': tp.FONTE, 'fonteAlertas': al.FONTE, 'prev': None, 'alertas': []}
    if prev:
        dias = {}
        for k, v in prev.get('dias', {}).items():
            ceu = tp.ceu(v.get('simbolo'))
            dias[k] = {'min': v.get('min'), 'max': v.get('max'), 'chuva_mm': v.get('chuva_mm') or 0, 'ceu': ceu[0],
                       'icone': ceu[1]}
        agora = prev.get('agora') or {}
        saida['prev'] = {'cidade': prev.get('cidade', ''), 'dias': dias, 'agoraTemp': agora.get('temp')}
    saida['alertas'] = [{**x, 'inicio': _iso(x['inicio']), 'fim': _iso(x['fim'])} for x in al.para(c)]
    return saida


def _lugar(x):
    return {'nome': x.nome, 'uf': x.uf, 'lat': x.lat, 'lon': x.lon}


def procurar(a):
    return {'lugares': [_lugar(x) for x in tp.procurar(a.get('termo', ''))]}


def procurar_fora(a):
    return {'lugares': [_lugar(x) for x in tp.procurar_fora(a.get('termo', ''))]}


def escolher(a):
    tp.escolher_cidade(tp.Lugar(a['nome'], a.get('uf', ''), float(a['lat']), float(a['lon'])))
    return {'ok': True}


def contas_online(_a):
    import lavyn_ajustes as aj
    return {'ok': bool(aj.abrir_contas_online())}


COMANDOS = {f.__name__: f for f in (eventos, criar, apagar, editar, contatos, cidade, tempo, procurar, procurar_fora, escolher,
                                    contas_online)}

if __name__ == '__main__':
    try:
        r = COMANDOS[sys.argv[1]](json.loads(sys.stdin.read() or '{}'))
    except Exception as e:  # noqa: BLE001 — o erro vira aviso na tela
        r = {'erro': _erro_pt(e)}
    print(json.dumps(r, ensure_ascii=False))
