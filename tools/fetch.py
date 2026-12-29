"""Download the reviewed sources to raw/. Standard library only, no account and no token.

A source is refused when its licence text differs from the reviewed one, when the size is implausible or when
an archive holds unsafe paths. Nothing here changes the published data, see tools/update.py for that.

  python3 tools/fetch.py [--raw raw] [--only foreverdb]
"""
import argparse
import hashlib
import json
from pathlib import Path, PurePosixPath
import shutil
import sys
import tarfile
import tempfile
import urllib.request
import zipfile

ROOT = Path(__file__).resolve().parents[1]
SOURCES = ROOT/'tools'/'sources.json'


class Refused(Exception):
    pass


def digest(data):
    return hashlib.sha256(data).hexdigest()


def download(url, path, limit, opener=urllib.request.urlopen):
    if not url.startswith('https://'):
        raise Refused('only https is allowed')
    request = urllib.request.Request(url, headers={'User-Agent': 'addon-data-import/1'})
    size = 0
    with opener(request, timeout=120) as answer, path.open('wb') as out:
        while block := answer.read(1 << 20):
            size += len(block)
            if size > limit:
                raise Refused(f'larger than {limit} bytes')
            out.write(block)
    return size


def licence_text(source, path, tmp, opener):
    rule = source['licence']
    if 'url' in rule:
        target = tmp/'licence'
        download(rule['url'], target, 1_000_000, opener)
        return target.read_bytes()
    if path.suffix == '.zip':
        with zipfile.ZipFile(path) as z:
            return z.read(rule['member'])
    with tarfile.open(path) as t:
        for member in t:
            if member.isfile() and member.name.partition('/')[2] == rule['member']:
                return t.extractfile(member).read()
    raise Refused('no licence text')


def unpack(path, keep, target):
    """Regular files below the allowed paths only. Links and paths outside of the target are never written."""
    count = 0
    with tarfile.open(path) as t:
        for member in t:
            name = PurePosixPath(member.name.partition('/')[2])
            if not member.isfile() or name.is_absolute() or '..' in name.parts:
                continue
            if not any(str(name) == k or k.endswith('/') and str(name).startswith(k) for k in keep):
                continue
            file = target/name
            file.parent.mkdir(parents=True, exist_ok=True)
            with t.extractfile(member) as source, file.open('wb') as out:
                shutil.copyfileobj(source, out)
            count += 1
    return count


def fetch(raw, only=None, opener=urllib.request.urlopen, sources=None):
    sources = sources or json.loads(SOURCES.read_text(encoding='utf8'))
    raw.mkdir(parents=True, exist_ok=True)
    lock = raw/'sources.lock.json'
    result = json.loads(lock.read_text()) if lock.exists() else {}
    with tempfile.TemporaryDirectory(dir=raw) as folder:
        tmp = Path(folder)
        for key, source in sources.items():
            if only and key != only:
                continue
            new = tmp/source['file']
            size = download(source['url'].format(**source), new, source['limit'], opener)
            if size < source['minimum']:
                raise Refused(f'{key}: only {size} bytes')
            found = digest(licence_text(source, new, tmp, opener))
            if found != source['licence']['sha256']:
                raise Refused(f"{key}: the licence text changed ({found}). Review it and update tools/sources.json first")
            entry = dict(sha256=digest(new.read_bytes()), bytes=size, licence=found)
            if 'revision' in source:
                entry['revision'] = source['revision']
            if 'keep' in source:
                target = tmp/key
                entry['files'] = unpack(new, source['keep'], target)
                if not entry['files']:
                    raise Refused(f'{key}: no expected file in the archive')
                shutil.rmtree(raw/key, ignore_errors=True)
                target.replace(raw/key)
            new.replace(raw/source['file'])
            entry['changed'] = (result.get(key) or {}).get('sha256') != entry['sha256']
            result[key] = entry
            print(key, size, 'bytes', 'new' if entry['changed'] else 'unchanged', entry['sha256'][:16])
    lock.write_text(json.dumps(result, indent=2)+'\n')
    return result


def main():
    parser = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter)
    parser.add_argument('--raw', type=Path, default=ROOT/'raw')
    parser.add_argument('--only', choices=json.loads(SOURCES.read_text(encoding='utf8')))
    args = parser.parse_args()
    try:
        fetch(args.raw, args.only)
    except (Refused, OSError) as e:
        sys.exit(f'refused: {e}')


if __name__ == '__main__':
    main()
