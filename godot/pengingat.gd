# Update terakhir: Sabtu, 19/12/2026 19:30 WIB
# Pasang / batalkan notifikasi lokal. Waktunya dihitung di Meta.reminders (aturan murni), Java hanya menyalakan alarm.
extends RefCounted

const IZIN := "android.permission.POST_NOTIFICATIONS"


static func schedule(profile: Dictionary, on: bool) -> void:
	if not Engine.has_singleton("AndroidRuntime"):
		return
	var activity = Engine.get_singleton("AndroidRuntime").getActivity()
	var java = JavaClassWrapper.wrap("com.rimba.tycoon.Pengingat")
	if not java:
		return
	for id in [1, 2]:
		java.batalkan(activity, id)
	if on:
		for r in Meta.reminders(profile, int(Time.get_unix_time_from_system())):
			java.jadwalkan(activity, r[0], r[1] * 1000, r[2], r[3])
	JavaClassWrapper.get_exception()  # galat Java tidak boleh tertinggal
