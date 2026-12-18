# Update terakhir: Jumat, 18/12/2026 17:49 WIB
# Kenapa aplikasi tertutup sendiri, tanpa kabel USB: Android 11+ mencatat sebab tiap aplikasi berhenti,
# ditambah "jejak" terakhir (sedang di layar apa, memori berapa) dan baris ERROR dari log game.
extends RefCounted

const JEJAK := "user://jejak.txt"
# nomor sebab dari Android (ApplicationExitInfo) yang berarti bermasalah; keluar biasa tidak dilaporkan
const REASONS := {2: "dihentikan sinyal", 3: "memori HP penuh", 4: "galat Java", 5: "galat mesin (native)",
	6: "macet / tidak merespons", 7: "gagal mulai", 9: "boros sumber daya"}


static func mark(where: String, memory: int) -> void:
	var f := FileAccess.open(JEJAK, FileAccess.WRITE)
	if f:
		f.store_string("%s · %d MB · %s" % [where, memory, Time.get_datetime_string_from_system(false, true)])


# Dipanggil sekali saat game dibuka, sebelum mark() pertama. Kosong = tidak ada masalah baru.
static func read(seen: int) -> Dictionary:
	if not Engine.has_singleton("AndroidRuntime"):
		return {}
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var manager = activity.getSystemService("activity")
	if not manager.has_java_method("getHistoricalProcessExitReasons"):
		return {}
	var list = manager.getHistoricalProcessExitReasons(activity.getPackageName(), 0, 5)
	if JavaClassWrapper.get_exception() or not list:
		return {}
	var each = list.iterator()  # list.get(i) tertabrak Object.get() milik Godot: hasilnya selalu null
	while each.hasNext():
		var info = each.next()
		var when := int(info.getTimestamp())
		var reason := int(info.getReason())
		if when <= seen or not REASONS.has(reason):
			continue
		var note = info.getDescription()
		return {"at": when, "text": "%s (kode %d, status %d) %s\nterakhir: %s\nmemori sistem: %d MB\nHP: %s, %s\n%s" % [
			REASONS[reason], reason, int(info.getStatus()), str(note) if note else "",
			FileAccess.get_file_as_string(JEJAK), int(info.getRss()) / 1024, OS.get_model_name(), OS.get_version(), _errors()]}
	return {}


# Baris ERROR terakhir dari log sesi sebelumnya.
static func _errors() -> String:
	var files := Array(DirAccess.get_files_at("user://logs")).filter(func(f): return f != "godot.log")
	if files.is_empty():
		return ""
	files.sort()
	var lines := Array(FileAccess.get_file_as_string("user://logs/" + files[-1]).split("\n")).filter(func(l): return "ERROR" in l)
	return "\n".join(lines.slice(-6))
