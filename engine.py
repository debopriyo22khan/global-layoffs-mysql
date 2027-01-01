"""Local build plus an optional connection to a dedicated MySQL 8 sandbox."""
import argparse
import csv
import getpass
import hashlib
import json
import os
from pathlib import Path

ROOT = Path(__file__).resolve().parent
DATA, SQL, RESULTS = [ROOT / x for x in ('data', 'sql', 'results')]


def source(file, fingerprint):
    path = DATA / file
    if hashlib.sha256(path.read_bytes()).hexdigest() != fingerprint:
        raise ValueError('Source differs from the reference extract. Review schema and benchmark tests first.')
    return path


def save_table(file, columns, rows):
    with file.open('w', encoding='utf-8', newline='') as out:
        writer = csv.writer(out, lineterminator='\n')
        writer.writerow(columns)
        writer.writerows(rows)


def literal(value):
    if value is None:
        return 'NULL'
    return "'" + str(value).replace("'", "''") + "'"


def statements(table, columns, rows):
    """Single-line statements are kept small so the load works in Workbench."""
    staging = (SQL/'01_stage.sql').read_text(encoding='utf-8')
    model = (SQL/'02_model.sql').read_text(encoding='utf-8')
    # Maintained DDL has one statement per semicolon. Source strings are inserted separately.
    for part in staging.split(';'):
        if part.strip():
            yield part.strip()
    for start in range(0, len(rows), 12):
        batch = rows[start:start+12]
        values = ','.join('(' + ','.join(map(literal, r)) + ')' for r in batch)
        yield f"INSERT INTO {table} ({','.join(columns)}) VALUES {values}"
    for part in model.split(';'):
        if part.strip():
            yield part.strip()


def reports():
    for path in sorted((SQL/'reports').glob('*.sql')):
        first, query = path.read_text(encoding='utf-8').strip().split('\n', 1)
        assert first.startswith('-- fields ')
        yield path.stem, first[10:].split(','), query.strip().rstrip(';')


def render():
    rows = list(csv.DictReader((RESULTS/'01_detail.csv').open(encoding='utf-8')))
    if not rows:
        raise ValueError('No detail rows')
    # The page works directly from disk. No network, CDN or local web server.
    page = (ROOT/'web/layout.html').read_text(encoding='utf-8')
    page = page.replace('/*APP*/', (ROOT/'web/analysis.js').read_text(encoding='utf-8'))
    payload = json.dumps(rows, ensure_ascii=False, separators=(',', ':')).replace('<', r'\u003c')
    (ROOT/'index.html').write_text(page.replace('/*DATA*/', payload), encoding='utf-8')


def refresh(server, steps):
    import pymysql
    connection = pymysql.connect(user=server.user, host=server.host, port=server.port,
                                 password=getpass.getpass('MySQL password: '), charset='utf8mb4',
                                 autocommit=True)
    with connection, connection.cursor() as cur:
        for step in steps:
            cur.execute(step)
        results = {}
        for name, headers, query in reports():
            cur.execute(query)
            actual = [col[0] for col in cur.description]
            if headers != actual:
                raise ValueError(f'Check the output names for {name}: {actual}')
            result = cur.fetchall()
            if name.startswith('00_') and (len(result) != 1 or any(v != 0 for v in result[0])):
                raise ValueError(f'Quality checks failed: {result}')
            results[name] = (headers, result)
        for name, (headers, result) in results.items():
            save_table(RESULTS/(name+'.csv'), headers, result)


def run(prepare, after=None):
    cli = argparse.ArgumentParser(description=__doc__)
    cli.add_argument('--mysql', action='store_true', help='Rebuild the dedicated MySQL demo tables and update CSVs')
    cli.add_argument('--host', default='localhost')
    cli.add_argument('--port', type=int, default=3306)
    cli.add_argument('--user', default=os.environ.get('MYSQL_USER', 'root'))
    args = cli.parse_args()
    table, columns, rows = prepare()
    steps = list(statements(table, columns, rows))
    full = steps + ['-- '+name+'\n'+query for name, _, query in reports()]
    (SQL/'run_all.sql').write_text(';\n'.join(full)+';\n', encoding='utf-8')
    print(f'{len(rows):,} input rows | sql/run_all.sql ready')
    if args.mysql:
        refresh(args, steps)
        print('MySQL results refreshed')
    else:
        print('Offline mode uses the included MySQL exports. Add --mysql to refresh them.')
    if (RESULTS/'01_detail.csv').exists():
        render()
        if after:
            after()
        print('Open index.html')
