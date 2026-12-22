"""Independent source/SQLite smoke checks; does not compile or run Dart."""
from pathlib import Path
import re
import sqlite3
import tempfile
import ast

root = Path(__file__).resolve().parents[1]
dart_files = sorted(root.glob('lib/**/*.dart')) + sorted(root.glob('test/**/*.dart'))
for file in dart_files:
    for ref in re.findall(r"^import ['\"]([^'\"]+)['\"]", file.read_text(encoding='utf-8'), re.M):
        if ref.startswith('package:masroufi/'):
            assert (root/'lib'/ref[len('package:masroufi/'):]).is_file(), (file, ref)
        elif not ref.startswith(('package:', 'dart:')):
            assert (file.parent/ref).is_file(), (file, ref)
for file in (root/'scripts').glob('*.py'):
    ast.parse(file.read_text(encoding='utf-8'))
print(f'PASS: local imports in {len(dart_files)} Dart files; Python syntax')

schema = (root/'lib/services/database_service.dart').read_text(encoding='utf-8')
statements = re.findall(r"await\s+db\.execute\(\s*(?:'''(.*?)'''|'([^']+)')\s*,?\s*\);", schema, re.S)
assert len(statements) == 5
with tempfile.TemporaryDirectory() as tmp:
    path = Path(tmp)/'masroufi.db'
    db = sqlite3.connect(path)
    for a, b in statements:
        db.execute(a or b)
    values = ('Groceries', 2500, 'expense', 'food', '2026-12-20T00:00:00.000', '', '2026-12-20T00:00:00.000')
    sql = 'INSERT INTO transactions(title,amount_minor,type,category,date,notes,created_at) VALUES(?,?,?,?,?,?,?)'
    id1 = db.execute(sql, values).lastrowid
    id2 = db.execute(sql, ('Salary', 10000, 'income', 'salary', '2026-12-01T00:00:00.000', '', values[-1])).lastrowid
    assert db.execute('SELECT COUNT(*) FROM transactions WHERE date >= ? AND date < ?', ('2026-12-01T00:00:00.000','2027-01-01T00:00:00.000')).fetchone()[0] == 2
    db.execute('UPDATE transactions SET amount_minor=? WHERE id=?', (3000,id1))
    assert db.execute('SELECT SUM(CASE type WHEN \'income\' THEN amount_minor ELSE -amount_minor END) FROM transactions').fetchone()[0] == 7000
    for invalid in [0,-1]:
        try:
            db.execute(sql, (values[0],invalid,*values[2:]))
        except sqlite3.IntegrityError:
            pass
        else:
            raise AssertionError('Invalid amount accepted')
    db.execute('INSERT INTO budgets(month,year,amount_minor) VALUES(12,2026,5000)')
    db.execute('INSERT OR REPLACE INTO budgets(month,year,amount_minor) VALUES(12,2026,6000)')
    db.execute('INSERT INTO budgets(month,year,amount_minor) VALUES(1,2027,7000)')
    assert db.execute('SELECT COUNT(*) FROM budgets').fetchone()[0] == 2
    assert db.execute('SELECT amount_minor FROM budgets WHERE month=12 AND year=2026').fetchone()[0] == 6000
    db.execute('INSERT INTO settings VALUES(?,?)', ('currency','SYP'))
    db.execute('INSERT INTO exchange_rates_cache VALUES(?,?)', (1,'{"test":true}'))
    assert db.execute('SELECT (SELECT COUNT(*) FROM transactions) + (SELECT COUNT(*) FROM budgets)').fetchone()[0] == 4
    db.execute('DELETE FROM transactions WHERE id=?', (id2,))
    db.commit(); db.close()
    db = sqlite3.connect(path)
    assert db.execute('SELECT amount_minor FROM transactions').fetchall() == [(3000,)]
    assert db.execute('SELECT value FROM settings WHERE key=?', ('currency',)).fetchone()[0] == 'SYP'
    assert db.execute('SELECT payload FROM exchange_rates_cache').fetchone()[0] == '{"test":true}'
    assert db.execute('PRAGMA integrity_check').fetchone()[0] == 'ok'
    db.close()
print('PASS: actual schema, CRUD, monthly query, amount constraints, budget upsert, currency-lock query, settings/cache persistence, reopen, integrity_check')
print('Scope: source references and SQLite only. Run Flutter analysis, tests and builds separately.')
