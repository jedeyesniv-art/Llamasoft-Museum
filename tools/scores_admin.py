"""Looking after the online high scores (server/scores): a name that won't do, a score that can't be.
    python -I tools/scores_admin.py recent                     the last 100 scores (player's id, name, blocked, board, score, time)
    python -I tools/scores_admin.py players
    python -I tools/scores_admin.py rename ID NAME             (they can change it again: block, if they do)
    python -I tools/scores_admin.py remove ID BOARD            one score
    python -I tools/scores_admin.py block | unblock | delete ID
The address and the admin key: the environment's SCORES_ADDRESS and SCORES_ADMIN_KEY, or the first two lines of
userdata\\scores_admin.txt (never in git)."""
import os, sys, urllib.error, urllib.request

ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
if len(sys.argv) < 2:
    sys.exit(__doc__)
at, key = os.environ.get('SCORES_ADDRESS'), os.environ.get('SCORES_ADMIN_KEY')
if not (at and key):
    try:
        at, key = open(os.path.join(ROOT, 'userdata', 'scores_admin.txt'), encoding='utf-8').read().split()[:2]
    except (OSError, ValueError):
        sys.exit('No address and key: see the top of this file.')
cmd = sys.argv[1:3] + ([' '.join(sys.argv[3:])] if len(sys.argv) > 3 else [])   # (a name or a board may have spaces)
q = urllib.request.Request(at.rstrip('/') + '/v1/admin', '\t'.join(cmd).encode(), {'Authorization': 'Bearer ' + key, 'User-Agent': 'LlamasoftMuseum'})
try:
    print(urllib.request.urlopen(q, timeout=20).read().decode(), end='')
except urllib.error.HTTPError as e:
    sys.exit('%d %s' % (e.code, e.read().decode().strip()))
