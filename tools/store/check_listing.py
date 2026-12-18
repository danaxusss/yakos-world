"""Check the store listing texts in docs/store/listing/ against store limits.

Usage: python3 tools/store/check_listing.py   (exit code 1 on any problem)
Each field is a level-2 heading followed by a ```text block.
"""
import re
import sys
from pathlib import Path

ROOT = Path(__file__).resolve().parents[2]
# (heading keyword, limit). Matched in order against each heading, lower-case.
LIMITS = [
    ('name', 30), ('اسم', 30), ('nom', 30),
    ('subtitle', 30), ('sous-titre', 30), ('العنوان الفرعي', 30),
    ('short', 80), ('courte', 80), ('القصير', 80),
    ('promo', 170), ('الترويجي', 170),
    ('keyword', 100), ('mots-clés', 100), ('المفتاحية', 100),
    ('full', 4000), ('complète', 4000), ('الكامل', 4000),
    ('new', 500), ('nouveautés', 500), ('الجديد', 500),
]
FIELD = re.compile(r'^## (.+?)\n```text\n(.*?)\n```', re.M | re.S)


def main():
    bad = 0
    for path in sorted((ROOT / 'docs/store/listing').glob('*.md')):
        fields = FIELD.findall(path.read_text(encoding='utf-8'))
        if len(fields) != 7:
            print(f'{path.name}: expected 7 fields, found {len(fields)}')
            bad += 1
        for heading, body in fields:
            limit = next((n for k, n in LIMITS if k in heading.lower()), None)
            if limit is None:
                print(f'{path.name}: no limit known for "{heading}"')
                bad += 1
                continue
            n = len(body)
            ok = n <= limit
            if 'keyword' in heading.lower() or 'mots' in heading.lower() or 'المفتاحية' in heading:
                ok = ok and ' ,' not in body and ', ' not in body
            print(f'{"ok " if ok else "BAD"} {path.name:6} {n:5}/{limit:<5} {heading}')
            bad += not ok
    sys.exit(1 if bad else 0)


if __name__ == '__main__':
    main()
