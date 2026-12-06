"""Busy random play as a retro8 --replay file (no command-line limit, unlike busy_input.py's --press list): the d-pad
held in a random direction for 3..40 frames at a time, fire pressed often, from frame F0 to F1.
Usage: python -I tools/busy_replay.py <out.csv> F0 F1 [seed] [fire_share 0..1]"""
import random, sys

out, f0, f1 = sys.argv[1], int(sys.argv[2]), int(sys.argv[3])
rnd = random.Random(int(sys.argv[4]) if len(sys.argv) > 4 else 7)
fire_share = float(sys.argv[5]) if len(sys.argv) > 5 else 0.6
dirs = [(0, 0), (0, -1), (0, 1), (-1, 0), (1, 0), (-1, -1), (1, 1), (-1, 1), (1, -1)]
with open(out, "w") as o:
    o.write("frame,ms,x,y,dx,dy,fire\n")   # (retro8's input-log columns)
    f = f0
    while f < f1:
        n = rnd.randint(3, 40)
        dx, dy = rnd.choice(dirs)
        fire_on = rnd.random() < fire_share
        for k in range(n):
            fire = 1 if fire_on and (k % 8) < 4 else 0   # (pressed and let go: games that fire on a new press)
            o.write(f"{f + k},0,0,0,{dx},{dy},{fire}\n")
        f += n
