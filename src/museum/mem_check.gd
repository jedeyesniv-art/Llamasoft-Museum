# mem_check.gd - a test, never in a visit (--x=memcheck): what the museum holds in memory, by kind, as it starts and then every
# second (the textures one by one: --x=texsteps). (Android closes the museum over about 2 GB: docs/android/ANDROID.md THE MUSEUM)
extends Node
var _t := 0.0
var _n := 0
static func say(where: String) -> void:
	var rd := RenderingServer.get_rendering_device()
	if rd != null: print("mem: %-26s the card: %5.0f MB, textures %5.0f, buffers %5.0f" % [where, rd.get_memory_usage(RenderingDevice.MEMORY_TOTAL) / 1e6, rd.get_memory_usage(RenderingDevice.MEMORY_TEXTURES) / 1e6, rd.get_memory_usage(RenderingDevice.MEMORY_BUFFERS) / 1e6])
	print("mem: %-26s program %5.0f MB (peak %5.0f)  textures %5.0f  buffers %4.0f  video %5.0f  objects %d nodes %d" % [where, OS.get_static_memory_usage() / 1e6, OS.get_static_memory_peak_usage() / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) / 1e6, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) / 1e6,
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) / 1e6, Performance.get_monitor(Performance.OBJECT_COUNT), Performance.get_monitor(Performance.OBJECT_NODE_COUNT)])
func _process(delta: float) -> void:
	_t += delta
	_n += 1
	if _n > 3 and _t < 1.0: return
	_t = 0.0
	say("frame %d" % _n)
