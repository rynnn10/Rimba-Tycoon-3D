# Update terakhir: Rabu, 16/12/2026 22:00 WIB
# Provinsi dan kota dari lokasi HP: LocationManager + Geocoder bawaan Android (tanpa plugin).
# Koordinat tidak disimpan dan tidak dikirim ke mana pun; yang dipakai hanya nama provinsi dan kota.
extends Node

signal done(province: String, city: String, note: String)  # note terisi bila gagal

const FINE := "android.permission.ACCESS_FINE_LOCATION"
const COARSE := "android.permission.ACCESS_COARSE_LOCATION"
const WAIT := 15.0  # detik menunggu titik lokasi baru sebelum memakai yang terakhir

var activity
var manager
var listener
var waiting := false


func ask() -> void:
	if waiting:
		return
	if not Engine.has_singleton("AndroidRuntime"):
		done.emit("", "", "Lokasi otomatis hanya ada di HP Android")
		return
	if _granted():
		_locate()
		return
	get_tree().on_request_permissions_result.connect(_permission)
	OS.request_permissions()  # Android 12+: izin teliti dan kira-kira harus diminta bersamaan


func _granted() -> bool:
	var list := OS.get_granted_permissions()
	return FINE in list or COARSE in list


func _permission(permission: String, granted: bool) -> void:
	if permission != FINE and permission != COARSE:
		return
	if granted or permission == COARSE:
		get_tree().on_request_permissions_result.disconnect(_permission)
		if _granted():
			_locate()
		else:
			done.emit("", "", "Izin lokasi ditolak. Aktifkan di setelan aplikasi.")


func _providers() -> Array:
	var out := []
	var list = manager.getProviders(true)
	for i in list.size():
		var name := str(list.get(i))
		if name != "passive":
			out.append(name)
	return out


func _locate() -> void:
	activity = Engine.get_singleton("AndroidRuntime").getActivity()
	manager = activity.getSystemService("location")
	var providers := _providers()
	if providers.is_empty():
		done.emit("", "", "Nyalakan lokasi (GPS) di HP dulu")
		return
	waiting = true
	listener = JavaClassWrapper.create_proxy(self, PackedStringArray(["android.location.LocationListener"]))
	var looper = JavaClassWrapper.wrap("android.os.Looper").getMainLooper()
	for name in providers:
		manager.requestSingleUpdate(name, listener, looper)
		JavaClassWrapper.get_exception()  # penyedia yang ditolak dilewati
	get_tree().create_timer(WAIT).timeout.connect(_give_up)


# Dipanggil Android (utas lain): dilempar balik ke utas game.
func onLocationChanged(value) -> void:
	_found.call_deferred(value)


func onProviderEnabled(_name) -> void:
	pass


func onProviderDisabled(_name) -> void:
	pass


func onStatusChanged(_name, _status, _extras) -> void:
	pass


func onFlushComplete(_code) -> void:
	pass


# Tidak dapat titik baru: pakai lokasi terakhir yang diketahui HP.
func _give_up() -> void:
	if not waiting:
		return
	var best = null
	for name in _providers():
		var last = manager.getLastKnownLocation(name)
		JavaClassWrapper.get_exception()
		if last and (not best or last.getTime() > best.getTime()):
			best = last
	if best:
		_found(best)
		return
	_stop()
	done.emit("", "", "Lokasi belum didapat. Coba di tempat terbuka.")


func _stop() -> void:
	waiting = false
	manager.removeUpdates(listener)


func _found(value) -> void:
	if not waiting or not value:
		return
	if not value.has_java_method("getLatitude"):  # Android baru bisa mengirim daftar
		value = value.get(0)
	_stop()
	# ponytail: geocoder berjalan di utas game (sekejap tersendat); pindahkan ke thread bila terasa
	var geocoder = JavaClassWrapper.wrap("android.location.Geocoder").Geocoder(activity)
	var list = geocoder.getFromLocation(value.getLatitude(), value.getLongitude(), 1)
	if JavaClassWrapper.get_exception() or not list or list.size() == 0:
		done.emit("", "", "Nama daerah butuh internet. Coba lagi atau isi sendiri.")
		return
	var address = list.get(0)
	var city = address.getSubAdminArea()
	if not city:
		city = address.getLocality()
	var province = address.getAdminArea()
	done.emit(str(province) if province else "", str(city) if city else "", "")
