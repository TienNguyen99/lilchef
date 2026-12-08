"""Chuyển file vào archive/ giữ nguyên đường dẫn (kèm .import/.uid). argv: danh sách JSON hoặc đường dẫn."""
import os, sys, json, subprocess, shutil
ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
os.chdir(ROOT)
items = json.load(open(sys.argv[1])) if sys.argv[1].endswith('.json') else sys.argv[1:]
for p in items:
    for q in (p, p + '.import', p + '.uid'):
        if not os.path.exists(q):
            continue
        dst = os.path.join('archive', q)
        os.makedirs(os.path.dirname(dst), exist_ok=True)
        tracked = subprocess.run(['git', 'ls-files', '--error-unmatch', q], capture_output=True).returncode == 0
        if tracked:
            subprocess.run(['git', 'mv', q, dst], check=True)
        else:
            shutil.move(q, dst)
print('moved', len(items))
