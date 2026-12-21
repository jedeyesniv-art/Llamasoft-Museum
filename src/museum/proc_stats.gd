# proc_stats.gd - THE MACHINE'S PROCESSOR, PROGRAM BY PROGRAM (owner 2026-12-21, from the Steam Deck: the Tempest Zone
# ~20 fps, the performance log's own timings ~12 ms of each ~50 - the rest unseen). On Linux - and on the Steam Deck
# under Proton, which shows Linux's own files as drive Z: - read from /proc and /sys: how busy the processor was, each
# program's share of it (% of one core: museum.exe, vlm.exe, retro8.exe, wineserver ...), the cores' clock, how busy
# the GPU is at that moment. Some hundreds of small files: read on a worker thread, once a line of the performance log
# (perf_log.gd). Elsewhere (Windows itself) nothing: root is "".
# MEMORY TOO (owner 2026-12-21: "still a large stutter entering the Neon Void" - the Deck's log had a frame of 3.5 s
# there, kswapd0, Linux's swapper, at 109 % of a core): the memory free and the swap in use (/proc/meminfo), what
# was swapped in and out (/proc/vmstat), each program's memory (/proc/<pid>/statm) and the pages it waited on the disk
# for (majflt).
# (tests: LLAMA_PROCROOT=<folder> - a made-up /proc there, its /sys in <folder>/sys)
extends RefCounted

const USER_HZ := 100.0               # /proc's clock ticks a second (Linux's USER_HZ)
const SHOWN := 8                     # the busiest programs named on a line
const PAGE := 4096                   # /proc's pages (x86-64 Linux)
var root := ""                       # /proc: "Z:/proc" (Proton), "/proc" (Linux), "" none
var sys_root := ""                   # /sys beside it
var _task := -1
var _now := {}                       # the sample being read (the worker's) ...
var _last := {}                      # ... and the one before it


func _init() -> void:
	var env := OS.get_environment("LLAMA_PROCROOT")
	if env != "":
		root = env
		sys_root = env.path_join("sys")
	elif OS.get_name() == "Windows":
		if FileAccess.file_exists("Z:/proc/stat"):
			root = "Z:/proc"
			sys_root = "Z:/sys"
	elif OS.get_name() == "Linux" and FileAccess.file_exists("/proc/stat"):
		root = "/proc"
		sys_root = "/sys"


# Starts a sample (the log's start, each line's end); done() says when it has been read.
func start() -> void:
	if root == "" or _task >= 0: return
	_task = WorkerThreadPool.add_task(func() -> void: _now = _sample())


func done() -> bool:
	if _task < 0: return true
	if not WorkerThreadPool.is_task_completed(_task): return false
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	return true


# (after done()) What changed from the sample before to the new one: "" for the first, or with no /proc.
func text() -> String:
	var a := _last
	var b := _now
	_last = _now
	_now = {}
	if a.is_empty() or b.is_empty(): return ""
	var secs := maxf((int(b.t) - int(a.t)) / 1e6, 0.001)
	var out := PackedStringArray()
	if (a.cpu as Array).size() == 2 and (b.cpu as Array).size() == 2 and int(b.cpu[1]) > int(a.cpu[1]):
		out.append("processor %.0f%% busy (%d threads)" % [100.0 * (int(b.cpu[0]) - int(a.cpu[0])) / (int(b.cpu[1]) - int(a.cpu[1])), int(b.n)])
	if float(b.mhz) > 0.0: out.append("cores at %.0f MHz" % float(b.mhz))
	if int(b.gpu) >= 0: out.append("GPU %d%% busy at the line's end" % int(b.gpu))
	var by_name := {}                # the same program's processes together (wine's helpers come several of a name)
	for k in b.procs:
		if not a.procs.has(k): continue
		var name: String = (k as String).substr((k as String).find(" ") + 1)
		by_name[name] = float(by_name.get(name, 0.0)) + (int(b.procs[k]) - int(a.procs[k])) / USER_HZ / secs * 100.0
	var rows: Array = []
	for name in by_name:
		if float(by_name[name]) >= 2.0: rows.append([by_name[name], name])
	rows.sort_custom(func(x, y): return x[0] > y[0])
	var named := PackedStringArray()
	for r in rows.slice(0, SHOWN): named.append("%s %.0f%%" % [r[1], r[0]])
	if not named.is_empty(): out.append("programs (% of a core): " + ", ".join(named))
	var mem := PackedStringArray()
	var mi: Dictionary = b.mem
	if mi.has("MemTotal") and mi.has("MemAvailable"):
		mem.append("memory: %.1f of %.1f GB free" % [int(mi.MemAvailable) / 1048576.0, int(mi.MemTotal) / 1048576.0])
	if int(mi.get("SwapTotal", 0)) > 0:
		mem.append("swap %.1f GB used" % ((int(mi.SwapTotal) - int(mi.get("SwapFree", 0))) / 1048576.0))
	var va: Dictionary = a.vm
	var vb: Dictionary = b.vm
	if va.has("pswpin") and vb.has("pswpin"):
		mem.append("swapped in %.1f, out %.1f MB/s" % [(int(vb.pswpin) - int(va.pswpin)) * PAGE / 1048576.0 / secs, (int(vb.pswpout) - int(va.pswpout)) * PAGE / 1048576.0 / secs])
	var res := {}                    # MB resident, and the pages waited on the disk for, by name
	var flt := {}
	for k in b.rss:
		var name: String = (k as String).substr((k as String).find(" ") + 1)
		res[name] = float(res.get(name, 0.0)) + int(b.rss[k]) * PAGE / 1048576.0
		if a.flt.has(k): flt[name] = int(flt.get(name, 0)) + int(b.flt[k]) - int(a.flt[k])
	var mrows: Array = []
	for name in res:
		if float(res[name]) >= 100.0: mrows.append([res[name], name])
	mrows.sort_custom(func(x, y): return x[0] > y[0])
	var mnamed := PackedStringArray()
	for r in mrows.slice(0, SHOWN): mnamed.append("%s %.0f" % [r[1], r[0]])
	if not mnamed.is_empty(): mem.append("programs (MB): " + ", ".join(mnamed))
	var frows: Array = []
	for name in flt:
		if int(flt[name]) >= 50: frows.append([flt[name], name])
	frows.sort_custom(func(x, y): return x[0] > y[0])
	var fnamed := PackedStringArray()
	for r in frows.slice(0, SHOWN): fnamed.append("%s %d" % [r[1], r[0]])
	if not fnamed.is_empty(): mem.append("pages waited for from the disk: " + ", ".join(fnamed))
	var rows2 := PackedStringArray()
	if not out.is_empty(): rows2.append("; ".join(out))
	if not mem.is_empty(): rows2.append("; ".join(mem))
	return "\n".join(rows2)


# (the worker's) One look at the machine.
func _sample() -> Dictionary:
	var out := {"t": Time.get_ticks_usec(), "cpu": [], "n": 0, "procs": {}, "mhz": 0.0, "gpu": -1, "mem": {}, "vm": {}, "rss": {}, "flt": {}}
	for line in _read(root.path_join("meminfo")).split("\n"):   # MemTotal:  16000000 kB
		var v := line.split(":")
		if v.size() == 2 and v[0] in ["MemTotal", "MemAvailable", "SwapTotal", "SwapFree"]: out.mem[v[0]] = int(v[1].strip_edges().split(" ")[0])
	for line in _read(root.path_join("vmstat")).split("\n"):
		var v := line.split(" ")
		if v.size() == 2 and v[0] in ["pswpin", "pswpout"]: out.vm[v[0]] = int(v[1])
	for line in _read(root.path_join("stat")).split("\n"):
		if line.begins_with("cpu "):   # cpu  user nice system idle iowait irq softirq steal ...
			var v := line.split(" ", false)
			var total := 0
			for i in range(1, v.size()): total += int(v[i])
			var idle := int(v[4]) + (int(v[5]) if v.size() > 5 else 0)
			out.cpu = [total - idle, total]
		elif line.begins_with("cpu"):
			out.n = int(out.n) + 1
	var d := DirAccess.open(root)
	if d != null:
		for pid in d.get_directories():
			if not pid.is_valid_int(): continue
			var t := _read(root.path_join(pid).path_join("stat"))   # pid (name) state ppid ... utime stime (14, 15)
			var a := t.find("(")
			var z := t.rfind(")")
			if a < 0 or z < a: continue
			var f := t.substr(z + 2).split(" ", false)
			if f.size() < 13: continue
			var key := pid + " " + t.substr(a + 1, z - a - 1)
			out.procs[key] = int(f[11]) + int(f[12])
			out.flt[key] = int(f[9])   # (majflt)
			var sm := _read(root.path_join(pid).path_join("statm")).split(" ", false)   # size resident ... (pages)
			if sm.size() > 1: out.rss[key] = int(sm[1])
	var mhz := 0.0
	var k := 0
	for i in int(out.n):
		var c := _read(sys_root.path_join("devices/system/cpu/cpu%d/cpufreq/scaling_cur_freq" % i)).strip_edges()
		if c.is_valid_int():
			mhz += int(c) / 1000.0
			k += 1
	if k > 0: out.mhz = mhz / k
	for card in ["card0", "card1"]:
		var g := _read(sys_root.path_join("class/drm/%s/device/gpu_busy_percent" % card)).strip_edges()
		if g.is_valid_int():
			out.gpu = int(g)
			break
	return out


# A file of /proc or /sys (they say they are empty: read to their end, not to their length).
static func _read(path: String) -> String:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null: return ""
	var b := f.get_buffer(65536)
	if not b.is_empty(): return b.get_string_from_utf8()
	var t := ""
	for i in 400:   # (line by line, should the whole-file read come back empty)
		var line := f.get_line()
		if f.eof_reached() and line == "": break
		t += line + "\n"
		if f.eof_reached(): break
	return t
