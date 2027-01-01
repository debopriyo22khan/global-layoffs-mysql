"""Keep the raw values intact. All business transformations live in MySQL."""
import csv
from engine import run, source

HASH = '65838343d9d92f7c5fd80f1b623cf45173c27fec2d0ab2d20aef1f395ea5761a'


def prepare():
    with source('layoffs.csv', HASH).open(encoding='utf-8-sig',newline='') as f:
        records = csv.reader(f)
        header = next(records)
        if len(header)!=9 or header[5]!='date':
            raise ValueError('Unexpected CSV header')
        rows = [[i]+row for i,row in enumerate(records,1)]
    if any(len(row)!=10 for row in rows):
        raise ValueError('Ragged CSV row')
    return 'source_events', ['source_id','company','city','industry','jobs_text','pct_text',
                             'when_text','stage_name','country','funding_text'], rows


if __name__=='__main__':
    run(prepare)
