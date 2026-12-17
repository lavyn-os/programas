# SPDX-FileCopyrightText: 2026 Os autores do Lavyn OS
# SPDX-License-Identifier: GPL-3.0-or-later
# Parte do Lavyn OS, software livre sob a GNU GPL versão 3 ou posterior; veja o arquivo LICENSE.
"""Agenda do Calendário do Lavyn: os eventos ficam na agenda do sistema (evolution-data-server), a mesma do relógio da
barra. Assim as contas Google/Microsoft/CalDAV adicionadas no sistema (Contas online) aparecem sozinhas, e o que se
cria aqui aparece no relógio. Sem a agenda do sistema, guarda num arquivo deste PC (~/.local/share/lavyn/calendario).

Eventos: dict(uid, titulo, inicio: datetime, fim: datetime, dia_todo: bool, agenda: nome, cor: '#RRGGBB', local: str)
"""
import json
import os
import uuid
from datetime import date, datetime, time, timedelta

from gi.repository import GLib

LOCAL = os.path.join(GLib.get_user_data_dir(), 'lavyn', 'calendario', 'eventos.json')

try:
    import gi
    gi.require_version('ECal', '2.0')
    gi.require_version('EDataServer', '1.2')
    gi.require_version('ICalGLib', '3.0')
    from gi.repository import ECal, EDataServer, ICalGLib
    TEM_EDS = True
except (ValueError, ImportError):
    TEM_EDS = False


def _dt_de_ical(t):
    """ICalGLib.Time → (datetime local, dia_todo)"""
    if t is None:
        return None, False
    if t.is_date():
        return datetime(t.get_year(), t.get_month(), t.get_day()), True
    tz = t.get_timezone()
    if t.is_utc() or (tz is None and t.get_tzid() == 'UTC'):
        dt = datetime(t.get_year(), t.get_month(), t.get_day(), t.get_hour(), t.get_minute(), t.get_second(),
                      tzinfo=__import__('datetime').timezone.utc).astimezone().replace(tzinfo=None)
        return dt, False
    return datetime(t.get_year(), t.get_month(), t.get_day(), t.get_hour(), t.get_minute(), t.get_second()), False


def _fuso_local():
    """nome do fuso deste PC (ex.: America/Sao_Paulo)"""
    try:
        with open('/etc/timezone') as f:
            nome = f.read().strip()
            if nome:
                return nome
    except OSError:
        pass
    try:
        alvo = os.path.realpath('/etc/localtime')
        if '/zoneinfo/' in alvo:
            return alvo.split('/zoneinfo/', 1)[1]
    except OSError:
        pass
    return 'America/Sao_Paulo'


class Agenda:
    def __init__(self):
        self.clientes = []          # [(fonte, cliente, cor, nome)]
        self.registro = None
        self.fuso = _fuso_local()
        self.zona = ICalGLib.Timezone.get_builtin_timezone(self.fuso) if TEM_EDS else None
        if TEM_EDS:
            try:
                self.registro = EDataServer.SourceRegistry.new_sync(None)
                for fonte in self.registro.list_sources(EDataServer.SOURCE_EXTENSION_CALENDAR):
                    if not fonte.get_enabled():
                        continue
                    ext = fonte.get_extension(EDataServer.SOURCE_EXTENSION_CALENDAR)
                    try:
                        cli = ECal.Client.connect_sync(fonte, ECal.ClientSourceType.EVENTS, 15, None)
                    except GLib.Error:
                        continue
                    # as horas voltam no fuso deste PC (sem isto vinham em UTC: 15h aparecia como 12h)
                    if self.zona is not None:
                        cli.set_default_timezone(self.zona)
                    self.clientes.append((fonte, cli, ext.get_color() or '#106681', fonte.get_display_name()))
            except GLib.Error:
                self.clientes = []

    @property
    def do_sistema(self):
        return bool(self.clientes)

    def contas(self):
        """[(nome, cor)] das agendas ligadas"""
        if self.clientes:
            return [(n, c) for _f, _cl, c, n in self.clientes]
        return [('Neste PC', '#6E8B3D')]

    # ───────── ler ─────────
    def eventos(self, ini: date, fim: date):
        """eventos que acontecem entre ini e fim (inclusive), já com as repetições abertas"""
        if not self.clientes:
            return [e for e in self._ler_local() if ini <= e['inicio'].date() <= fim]
        a = int(datetime.combine(ini, time.min).timestamp())
        b = int(datetime.combine(fim + timedelta(days=1), time.min).timestamp())
        saida = []
        for _f, cli, cor, nome in self.clientes:
            def cada(icomp, inst_ini, inst_fim, *_x, cor=cor, nome=nome):
                try:
                    i, todo = _dt_de_ical(inst_ini)
                    f, _ = _dt_de_ical(inst_fim)
                    saida.append(dict(uid=icomp.get_uid(), titulo=icomp.get_summary() or '(sem título)', inicio=i,
                                      fim=f or i, dia_todo=todo, agenda=nome, cor=cor,
                                      local=icomp.get_location() or ''))
                except Exception:  # noqa: BLE001
                    pass
                return True
            try:
                cli.generate_instances_sync(a, b, None, cada)
            except (GLib.Error, TypeError):
                continue
        return sorted(saida, key=lambda e: (e['inicio'].date(), not e['dia_todo'], e['inicio']))

    # ───────── criar ─────────
    def criar(self, titulo, inicio: datetime, fim: datetime = None, dia_todo=False, local=''):
        fim = fim or (inicio + (timedelta(days=1) if dia_todo else timedelta(hours=1)))
        if not self.clientes:
            evs = self._ler_local()
            evs.append(dict(uid=str(uuid.uuid4()), titulo=titulo, inicio=inicio, fim=fim, dia_todo=dia_todo,
                            agenda='Neste PC', cor='#6E8B3D', local=local))
            self._gravar_local(evs)
            return True
        # prefere a agenda pessoal deste PC (system-calendar); as das contas ficam como estão
        alvo = next((c for c in self.clientes if c[0].get_uid() == 'system-calendar'), self.clientes[0])
        fmt = '%Y%m%d' if dia_todo else '%Y%m%dT%H%M%S'
        tipo = ';VALUE=DATE' if dia_todo else (f';TZID={self.fuso}' if self.zona is not None else '')
        ics = ('BEGIN:VEVENT\r\n'
               f'UID:{uuid.uuid4()}@lavyn\r\n'
               f'DTSTAMP:{datetime.utcnow().strftime("%Y%m%dT%H%M%SZ")}\r\n'
               f'DTSTART{tipo}:{inicio.strftime(fmt)}\r\n'
               f'DTEND{tipo}:{fim.strftime(fmt)}\r\n'
               f'SUMMARY:{titulo}\r\n' + (f'LOCATION:{local}\r\n' if local else '') +
               'END:VEVENT\r\n')
        try:
            comp = ICalGLib.Component.new_from_string(ics)
            alvo[1].create_object_sync(comp, ECal.OperationFlags.NONE, None)
            return True
        except GLib.Error as e:
            print('calendário: não deu para criar o evento:', e.message)
            return False

    def apagar(self, ev):
        if not self.clientes:
            self._gravar_local([e for e in self._ler_local() if e['uid'] != ev['uid']])
            return True
        for _f, cli, _c, nome in self.clientes:
            if nome == ev['agenda']:
                try:
                    cli.remove_object_sync(ev['uid'], None, ECal.ObjModType.ALL, ECal.OperationFlags.NONE, None)
                    return True
                except GLib.Error:
                    return False
        return False

    # ───────── arquivo local (sem a agenda do sistema) ─────────
    def _ler_local(self):
        try:
            with open(LOCAL) as f:
                dados = json.load(f)
        except (OSError, ValueError):
            return []
        for e in dados:
            e['inicio'] = datetime.fromisoformat(e['inicio'])
            e['fim'] = datetime.fromisoformat(e['fim'])
        return dados

    def _gravar_local(self, evs):
        os.makedirs(os.path.dirname(LOCAL), exist_ok=True)
        with open(LOCAL + '.tmp', 'w') as f:
            json.dump([{**e, 'inicio': e['inicio'].isoformat(), 'fim': e['fim'].isoformat()} for e in evs], f,
                      ensure_ascii=False, indent=1)
        os.replace(LOCAL + '.tmp', LOCAL)


# ───────── anotações do dia (um arquivo só, neste PC) ─────────
NOTAS = os.path.join(GLib.get_user_data_dir(), 'lavyn', 'calendario', 'anotacoes.json')


def ler_notas():
    try:
        with open(NOTAS) as f:
            return json.load(f)
    except (OSError, ValueError):
        return {}


def gravar_nota(dia: date, texto):
    n = ler_notas()
    if texto.strip():
        n[dia.isoformat()] = texto
    else:
        n.pop(dia.isoformat(), None)
    os.makedirs(os.path.dirname(NOTAS), exist_ok=True)
    with open(NOTAS + '.tmp', 'w') as f:
        json.dump(n, f, ensure_ascii=False, indent=1)
    os.replace(NOTAS + '.tmp', NOTAS)


# ───────── contatos (agenda de contatos do sistema; aniversários entram no calendário) ─────────
def contatos():
    """[(nome, telefone, email, aniversário date|None)] dos catálogos de endereços do sistema"""
    try:
        gi.require_version('EBook', '1.2')
        gi.require_version('EBookContacts', '1.2')
        from gi.repository import EBook, EBookContacts
        reg = EDataServer.SourceRegistry.new_sync(None) if TEM_EDS else None
        if reg is None:
            gi.require_version('EDataServer', '1.2')
            from gi.repository import EDataServer as EDS
            reg = EDS.SourceRegistry.new_sync(None)
            ext = EDS.SOURCE_EXTENSION_ADDRESS_BOOK
        else:
            ext = EDataServer.SOURCE_EXTENSION_ADDRESS_BOOK
    except (ValueError, ImportError, GLib.Error, NameError):
        return []
    saida = []
    for fonte in reg.list_sources(ext):
        if not fonte.get_enabled():
            continue
        try:
            cli = EBook.BookClient.connect_sync(fonte, 15, None)
            q = EBookContacts.BookQuery.any_field_contains('').to_string()
            _ok, lista = cli.get_contacts_sync(q, None)
        except (GLib.Error, TypeError):
            continue
        for c in lista or []:
            nome = c.get_property('full-name') or c.get_property('file-as') or ''
            if not nome:
                continue
            tel = c.get_property('primary-phone') or c.get_property('mobile-phone') or ''
            mail = c.get_property('email-1') or ''
            aniv = None
            b = c.get_property('birth-date')
            if b and getattr(b, 'year', 0):
                try:
                    aniv = date(b.year, b.month, b.day)
                except (ValueError, TypeError):
                    aniv = None
            saida.append((nome, tel, mail, aniv))
    return sorted(saida, key=lambda x: x[0].lower())
