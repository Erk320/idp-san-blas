"""Convierte la salida de `flutter test --machine` en anotaciones de GitHub Actions.

Uso: flutter test --machine > results.jsonl; python3 tool/test_annotations.py results.jsonl
Sale con código 1 si alguna prueba falló.
"""
import json
import sys


def esc(text: str) -> str:
    return text.replace('%', '%25').replace('\r', '').replace('\n', '%0A')


def main(path: str) -> int:
    names, errors, failed = {}, {}, set()
    passed = 0
    with open(path, encoding='utf-8') as fh:
        for line in fh:
            line = line.strip()
            if not line.startswith('{'):
                continue
            ev = json.loads(line)
            kind = ev.get('type')
            if kind == 'testStart':
                names[ev['test']['id']] = ev['test']['name']
            elif kind == 'print' and ev.get('testID') is not None:
                errors.setdefault(ev['testID'], []).append(ev['message'])
            elif kind == 'error':
                errors.setdefault(ev['testID'], []).append(ev['error'])
            elif kind == 'testDone' and not ev.get('hidden'):
                if ev['result'] == 'success':
                    passed += 1
                else:
                    failed.add(ev['testID'])

    for tid in sorted(failed):
        message = '\n---\n'.join(errors.get(tid, ['(sin mensaje)']))[:1800]
        print(f"::error title={esc(names.get(tid, str(tid)))}::{esc(message)}")
    print(f'{passed} pruebas pasaron, {len(failed)} fallaron.')
    return 1 if failed else 0


if __name__ == '__main__':
    sys.exit(main(sys.argv[1]))
