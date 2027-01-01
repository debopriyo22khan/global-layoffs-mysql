"""Run from this project's root with python -m unittest discover -s tests -v."""
import csv
from collections import Counter
from decimal import Decimal as D
import unittest
import build
from engine import ROOT, RESULTS, DATA, reports, statements


def read(path):
    with path.open(encoding='utf-8-sig', newline='') as f:
        return list(csv.DictReader(f))


def output(stem):
    return read(RESULTS/(stem+'.csv'))


class Checks(unittest.TestCase):
    def test_workbench_bundle(self):
        commands = list(statements(*build.prepare()))
        commands += ['-- '+n+'\n'+q for n,_,q in reports()]
        self.assertEqual(';\n'.join(commands)+';\n',(ROOT/'sql/run_all.sql').read_text(encoding='utf-8'))

    def test_reports(self):
        for name, header, _ in reports():
            data = output(name)
            self.assertTrue(data,name)
            self.assertEqual(list(data[0]),header)
        self.assertTrue(all(D(n)==0 for n in output('00_checks')[0].values()))

    def test_exclusions(self):
        raw=read(DATA/'layoffs.csv')
        seen=set()
        rejections={}
        for i,r in enumerate(raw,1):
            record=tuple(r.values())
            if record in seen:
                rejections[str(i)]='Duplicate'
            elif all(r[c] in ('','NULL') for c in ['total_laid_off','percentage_laid_off']):
                rejections[str(i)]='Neither measure'
            seen.add(record)
        self.assertEqual(rejections,{r['source_id']:r['reason'] for r in output('03_audit')})
        self.assertEqual(Counter(rejections.values()),{'Duplicate':5,'Neither measure':361})
        self.assertEqual(len(output('01_detail'))+len(rejections),len(raw))

    def test_timeline(self):
        from datetime import datetime
        raw=read(DATA/'layoffs.csv')
        retained={int(r['source_id']) for r in output('01_detail')}
        monthly=Counter()
        for i,r in enumerate(raw,1):
            if i in retained and r['date'] not in ('NULL','') and r['total_laid_off'].isdigit():
                month=datetime.strptime(r['date'],'%m/%d/%Y').strftime('%Y-%m')
                monthly[month]+=int(r['total_laid_off'])
        self.assertEqual(dict(monthly),{r['ym']:int(r['reported_jobs']) for r in output('05_monthly')})
        self.assertEqual(monthly.most_common(1),[('2023-01',84714)])

    def test_undated(self):
        rows=output('04_undated')
        self.assertEqual([(r['company'],r['jobs']) for r in rows],[('Blackbaud','500')])
        overall=int(output('02_summary')[0]['reported_jobs'])
        self.assertEqual(overall,383659)
        self.assertEqual(overall-int(output('05_monthly')[-1]['cumulative_jobs']),500)

    def test_blank_counts_stay_unknown(self):
        unknown=[r for r in output('01_detail') if not r['jobs']]
        self.assertEqual(len(unknown),378)
        self.assertTrue(all(r['workforce_share']!='' for r in unknown))
