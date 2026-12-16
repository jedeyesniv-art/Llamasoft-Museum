"""A program's museum link tried without the museum: this plays the museum's side of src/exhibit.h - starts the
program with --exhibit=PORT, sends it ticks (a pad that can press buttons at chosen frames) and takes its pictures.

  python -I tools/exhibit_try.py OUT_PREFIX [--frames N] [--shot F[,F..]] [--press BUTTON@FROM-TO ..] [--port P] [--mode M] [--mode-at M@F]
         -- PROGRAM [its arguments]

BUTTON: an SDL gamepad button number or a name (a b x y back guide start ls rs lb rb up down left right).
Prints how many pictures came and their size; writes OUT_PREFIX_<frame>.png. The program is closed at the end.
"""
import socket, struct, subprocess, sys, time

NAMES = dict(a=0, b=1, x=2, y=3, back=4, guide=5, start=6, ls=7, rs=8, lb=9, rb=10, up=11, down=12, left=13, right=14)


def take(sock, n):
    got = bytearray()
    while len(got) < n:
        part = sock.recv(min(1 << 20, n - len(got)))
        if not part:
            raise ConnectionError("the program closed the link")
        got += part
    return bytes(got)


def main():
    args = sys.argv[1:]
    cut = args.index("--")
    mine, program = args[:cut], args[cut + 1:]
    out, frames, shots, presses, port, hz, mode, switch = mine[0], 600, [], [], 47900, 60.0, 0, None
    i = 1
    while i < len(mine):
        k, v = mine[i], mine[i + 1]
        if k == "--frames": frames = int(v)
        elif k == "--shot": shots = [int(x) for x in v.split(",")]
        elif k == "--port": port = int(v)
        elif k == "--hz": hz = float(v)
        elif k == "--mode": mode = int(v)
        elif k == "--mode-at": switch = tuple(int(x) for x in v.split("@"))   # M@F: mode M from frame F on   # the link's mode (exhibit_link.h Mode(): T2K 1 Original, 2 Remaster)
        elif k == "--press":
            b, span = v.split("@")
            lo, hi = span.split("-")
            presses.append((NAMES[b] if b in NAMES else int(b), int(lo), int(hi)))
        i += 2
    child = subprocess.Popen(program + ["--exhibit=%d" % port])
    sock = None
    for _ in range(150):
        try:
            sock = socket.create_connection(("127.0.0.1", port), timeout=1)
            break
        except OSError:
            if child.poll() is not None:
                print("the program ended before the link: exit", child.returncode)
                return 1
            time.sleep(0.1)
    if sock is None:
        child.kill()
        print("no link on port", port)
        return 1
    sock.settimeout(20)
    sock.setsockopt(socket.IPPROTO_TCP, socket.TCP_NODELAY, 1)
    from PIL import Image
    count, size, start = 0, None, time.time()
    try:
        for f in range(frames):
            if switch and f == switch[1]: mode = switch[0]
            buttons = 0
            for b, lo, hi in presses:
                if lo <= f < hi: buttons |= 1 << b
            sock.sendall(struct.pack("<IIfI6hHBB", 0x4B434954, f, hz, buttons, 0, 0, 0, 0, 0, 0, 1 | (128 if mode else 0), 255, mode))
            head = take(sock, 24)
            magic, w, h, work, seq, state, sound = struct.unpack("<IHHIIII", head)
            if magic != 0x4D415246:
                print("not a frame at", f)
                break
            pixels = take(sock, w * h * 4)
            take(sock, state + sound)
            count, size = count + 1, (w, h)
            if f in shots:
                Image.frombytes("RGBA", (w, h), pixels).convert("RGB").save("%s_%d.png" % (out, f))
            time.sleep(max(0.0, start + (f + 1) / hz - time.time()))
    except (ConnectionError, socket.timeout, OSError) as e:
        print("stopped at frame", count, "-", e)
    took = time.time() - start
    sock.close()
    try:
        child.wait(timeout=5)
    except subprocess.TimeoutExpired:
        child.kill()
    print("%d pictures, %s, %.1f a second, the program's exit: %s" % (count, size, count / max(took, 0.01), child.returncode))
    return 0


sys.exit(main())
