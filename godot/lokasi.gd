# Update terakhir: Jumat, 18/12/2026 11:17 WIB
# Provinsi dan kota dari lokasi HP: LocationManager + Geocoder bawaan Android (tanpa plugin).
# Koordinat tidak disimpan dan tidak dikirim ke mana pun; yang dipakai hanya nama provinsi dan kota.
# Sengaja tanpa callback dari Android: HP diminta mencari, lalu game mengintip hasilnya tiap detik.
extends Node

signal done(province: String, city: String, note: String)  # note terisi bila gagal

const FINE := "android.permission.ACCESS_FINE_LOCATION"
const COARSE := "android.permission.ACCESS_COARSE_LOCATION"
# Nama penyedia ditulis langsung: list.get(i) Java tertabrak Object.get() milik Godot dan menghasilkan null.
const PROVIDERS := ["fused", "network", "gps", "passive"]
const WAIT := 20.0  # detik mencari sebelum menyerah
const FRESH := 3600.0  # titik yang umurnya di bawah ini langsung dipakai
const FLAG_MUTABLE := 0x02000000  # wajib di Android 12+ untuk PendingIntent lokasi

var activity
var manager
var pending  # PendingIntent yang dipakai meminta lokasi baru
var waiting := false
var step := ""  # langkah yang sedang jalan, ikut ditampilkan bila gagal
var left := 0.0
var tick := 0.0
var last_error := ""  # galat Java terakhir, ikut ditampilkan supaya sebab gagalnya kelihatan


# Mengambil galat Java yang tertunda (bila ada) dan mengingat pesannya.
func _err() -> bool:
	var e = JavaClassWrapper.get_exception()
	if e:
		# has_method() selalu false untuk objek Java, jadi panggil toString() langsung
		last_error = str(e.toString()).left(160)
	return e != null


func _ready() -> void:
	get_tree().on_request_permissions_result.connect(_permission)


func ask() -> void:
	if waiting:
		return
	if not Engine.has_singleton("AndroidRuntime"):
		done.emit("", "", "Lokasi otomatis hanya ada di HP Android. Pilih dari daftar saja.")
		return
	waiting = true
	last_error = ""
	left = WAIT
	tick = 1.0
	step = "izin"
	if not _granted():
		OS.request_permissions()  # Android 12+: izin teliti dan kira-kira diminta bersamaan


func _granted() -> bool:
	var list := OS.get_granted_permissions()
	return FINE in list or COARSE in list


func _permission(permission: String, granted: bool) -> void:
	if waiting and step == "izin" and permission == COARSE and not granted and not _granted():
		_finish("", "", "Izin lokasi ditolak. Aktifkan di Setelan HP, atau pilih dari daftar.")


func _process(delta: float) -> void:
	if not waiting:
		return
	left -= delta
	tick += delta
	if step == "izin":
		if _granted():
			_start()
	elif step == "gps" and tick >= 1.0:
		tick = 0.0
		var best = _last()
		# titik lama baru dipakai kalau 8 detik tidak ada yang lebih segar
		if best and (Time.get_unix_time_from_system() - best.getTime() / 1000.0 < FRESH or left < WAIT - 8.0):
			_name_place(best)
			return
	if waiting and left <= 0.0:
		_finish("", "", "Lokasi belum didapat (langkah: %s%s). Coba di dekat jendela, atau pilih dari daftar." % [step, ", " + last_error if last_error != "" else ""])


func _start() -> void:
	step = "buka layanan lokasi"
	activity = Engine.get_singleton("AndroidRuntime").getActivity()
	manager = activity.getSystemService("location")
	if manager.getProviders(true).size() <= 1:  # hanya "passive" = lokasi HP mati
		_finish("", "", "Nyalakan Lokasi di HP dulu, lalu coba lagi.")
		return
	left = WAIT
	step = "minta titik baru"
	var intent = JavaClassWrapper.wrap("android.content.Intent").Intent("com.rimba.tycoon.LOKASI")
	intent.setPackage(activity.getPackageName())
	pending = JavaClassWrapper.wrap("android.app.PendingIntent").getBroadcast(activity, 0, intent, FLAG_MUTABLE)
	_err()
	if pending:
		for name_ in PROVIDERS.slice(0, 3):  # "passive" tidak bisa diminta mencari
			manager.requestSingleUpdate(name_, pending)
			_err()  # penyedia yang tidak ada atau ditolak dilewati
	step = "gps"


# Titik terbaru yang diketahui HP dari semua penyedia.
func _last():
	var best = null
	for name_ in PROVIDERS:
		var found = manager.getLastKnownLocation(name_)
		_err()
		if found and (not best or found.getTime() > best.getTime()):
			best = found
	return best


func _name_place(point) -> void:
	step = "cari nama daerah"
	# ponytail: geocoder berjalan di utas game (sekejap tersendat); pindahkan ke thread bila terasa
	var geocoder = JavaClassWrapper.wrap("android.location.Geocoder").Geocoder(activity)
	var list = geocoder.getFromLocation(point.getLatitude(), point.getLongitude(), 1)
	if _err() or not list or list.size() == 0:
		_finish("", "", "Titik didapat, tapi nama daerah gagal dicari (%s). Coba lagi atau pilih dari daftar." % (last_error if last_error != "" else "tanpa data"))
		return
	var address = list.iterator().next()  # bukan list.get(0): tertabrak Object.get()
	var city = address.getSubAdminArea()
	if not city:
		city = address.getLocality()
	var province = address.getAdminArea()
	_finish(str(province) if province else "", str(city) if city else "", "")


func _finish(province: String, city: String, note: String) -> void:
	waiting = false
	if manager and pending:
		manager.removeUpdates(pending)
		_err()
		pending = null
	done.emit(province, city, note)
