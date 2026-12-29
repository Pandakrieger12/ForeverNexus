"""Completeness of the database per category: for the add-on and for docs/datenbestand.md."""
import json

from import_data import KINDS, SCHEMAS

WAYS = {'d', 'b', 'v', 'q', 'c', 'w', 'l', 'how', 'skin'}
TITLES = dict(german='Deutscher Name', observed='In Forever beobachtet', sourced='Mindestens eine Quelle', confirmed='Quelle in Forever belegt',
              loot='Gemessene Dropchance', price='Kauf- oder Verkaufspreis', values='Werte (von anlegbaren)', materials='Quelle (von Materialien)',
              offers='Preis je Händlerangebot', position='Position', casts='Beobachtete Fähigkeiten', gold='Gold pro Leiche', start='Questgeber',
              finish='Abgabe', textDe='Deutsche Zielbeschreibung', target='Zielposition', before='Mit Vorquest', reward='Mit Gegenstand als Belohnung',
              origin='Lehrer oder Rezept bekannt', rank='Lernstufe aus Forever belegt', fee='Lehrgebühr', bosscasts='Bosse mit beobachteten Fähigkeiten',
              bossref='Bosse mit Fähigkeiten einschließlich Referenz', runs='Laufzeit und Ertrag gemessen', access='Zugangsregel erfasst', levels='Stufenbereich')


def measure(kinds, values, access, dust=()):
    """{'items': {'german': [known, of], ...}, ...}. The second number is what the first one can reach at most.
    dust: materials that come from disenchanting."""
    col = {k: {f: n for n, f in enumerate(v)} for k, v in SCHEMAS.items()}
    out = {}
    for kind, title in KINDS.items():
        rows = kinds[kind].values()
        found = out[title] = {}

        def add(name, test, of=None):
            some = [r for r in rows if of is None or of(*r)]
            found[name] = [sum(bool(test(*r)) for r in some), len(some)]
        add('german', lambda r, _: r[col[kind]['de']])
        if 'evidence' in col[kind] and kind != 'd':
            add('observed', lambda r, _: r[col[kind]['evidence']] == 'o')
        c = col[kind]
        if kind == 'i':
            add('sourced', lambda _, l: WAYS & set(l))
            add('confirmed', lambda _, l: {'d', 'b', 'c', 'skin'} & set(l) or ':o' in l.get('v', '')+l.get('q', ''))
            add('loot', lambda _, l: 'd' in l, lambda _, l: {'d', 'b'} & set(l))
            add('price', lambda r, _: r[c['buy']] or r[c['sell']])
            some = [i for i, (_, l) in kinds['i'].items() if 'u' in l]
            found['materials'] = [sum(bool(i in dust or WAYS & set(kinds['i'][i][1])) for i in some), len(some)]
            worn = [i for i, (r, _) in kinds['i'].items() if r[c['slot']] and r[c['type']] in (2, 4)]
            found['values'] = [sum(str(i) in values for i in worn), len(worn)]
            offers = [(i, cell.split(':')) for i, (_, l) in kinds['i'].items() for cell in l.get('v', '').split(';') if cell]
            found['offers'] = [sum(bool(len(p) > 1 and p[1] or kinds['i'][i][0][c['buy']]) for i, p in offers), len(offers)]
        elif kind == 'n':
            add('position', lambda _, l: 'pos' in l or 'in' in l)
            add('casts', lambda _, l: seen(l))
            add('gold', lambda r, _: r[c['gold']])
        elif kind == 'o':
            add('position', lambda _, l: 'pos' in l)
        elif kind == 'q':
            add('start', lambda _, l: 'start' in l)
            add('finish', lambda _, l: 'end' in l)
            add('textDe', lambda r, _: r[c['textDe']])
            add('target', lambda _, l: 'pos' in l)
            add('before', lambda _, l: 'any' in l or 'all' in l)
            add('reward', lambda _, l: 'reward' in l)
        elif kind == 'r':
            add('origin', lambda _, l: 'trainers' in l or 'books' in l)
            add('rank', lambda r, _: r[c['origin']])
            add('fee', lambda r, _: r[c['fee']], lambda _, l: 'trainers' in l)
        elif kind == 'd':
            bosses = [kinds['n'][int(b[1:])][1] for _, l in rows for g in l.get('bosses', '').split(';') if g for b in g.split(':')[0].split('+')]
            found['bosscasts'] = [sum(seen(l) for l in bosses), len(bosses)]
            found['bossref'] = [sum('cast' in l for l in bosses), len(bosses)]
            add('runs', lambda r, _: r[c['runs']])
            found['access'] = [sum(i in access for i in kinds['d']), len(kinds['d'])]
        elif kind == 'z':
            add('levels', lambda r, _: r[c['low']])
    return out


def seen(rel):
    return any(part.split(':')[1:2] not in ([], ['']) for part in rel.get('cast', '').split(';') if part)


def table(meta, found):
    """Small table for the add-on: count and completeness."""
    return {title: dict(count=v['count'], german=v['german'], observed=v.get('observed', 0), known=found.get(title, {}))
            for title, v in meta['coverage'].items()}


def markdown(meta, found, history):
    out = ['# Datenstatistik', '', '<!-- Erzeugt von tools/build.py. Nicht von Hand ändern. -->', '',
           f"Datenbankversion **{meta['version']}** · Quellstand {meta['date']} · Beobachtungen {meta['pack']} · Schema {meta['schema']}", '',
           'Jede Zeile nennt, bei wie vielen Einträgen die Angabe bekannt ist. Die Bezugsgröße steht dahinter, denn nicht jede Angabe ist '
           'bei jedem Eintrag möglich. Wie viele Einträge das Spiel insgesamt hat, ist unbekannt.']
    names = dict(items='Gegenstände', npcs='NPCs', objects='Objekte', quests='Quests', recipes='Rezepte', instances='Dungeons und Raids', zones='Zonen')
    for title, values in found.items():
        out += ['', f"## {names[title]} ({meta['coverage'][title]['count']:,})".replace(',', '.'), '', '| Angabe | Bekannt | Von | Anteil |', '| --- | ---: | ---: | ---: |']
        for key, (n, of) in values.items():
            out.append(f'| {TITLES[key]} | {n:,} | {of:,} | '.replace(',', '.')+f'{100*n/max(1, of):.1f} % |'.replace('.', ','))
    out += ['', '## Übereinstimmung unabhängiger Quellen', '',
            'Verglichen werden Angaben, die mindestens zwei Quellen unabhängig nennen. Abweichungen löst der Import nach festen Regeln oder zeigt sie als Konflikt.', '',
            '| Angabe | Gleich | Abweichend | Quote |', '| --- | ---: | ---: | ---: |']
    for name, (good, bad) in meta['compare'].items():
        out.append(f'| {name} | {good} | {bad} | '+f'{100*good/max(1, good+bad):.2f} % |'.replace('.', ','))
    out += ['', '## Datenbankversionen', '', '| Version | Gegenstände | NPCs | Quests | Neu | Geändert | Offene Konflikte | Veraltet markiert |', '| --- |'+' ---: |'*7]
    for h in history:
        total = lambda k: sum(c.get(k, 0) for c in h['changes'].values())
        out.append(f"| {h['version']} | {h['records']['items']} | {h['records']['npcs']} | {h['records']['quests']} | {total('new')} | {total('changed')} | {h['held']} | {h['stale']} |")
    return '\n'.join(out)+'\n'


def read(data):
    path = data/'history.json'
    return json.loads(path.read_text(encoding='utf8')) if path.exists() else []
