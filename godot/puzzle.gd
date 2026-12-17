# Update terakhir: Jumat, 18/12/2026 05:24 WIB
# Teka-teki petualangan: murni data. Semua dimainkan dengan memukul benda ("use").
class_name Puzzle
extends RefCounted

const COLORS := ["f43f5e", "38bdf8", "facc15", "4ade80"]
const COLOR_NAMES := ["Merah", "Biru", "Kuning", "Hijau"]
const HINTS := {
	"urutan": "Ingat urutan cahaya kristal, lalu pukul dengan urutan yang sama",
	"tuas": "Nyalakan SEMUA tuas. Satu pukulan juga membalik tetangganya",
	"angka": "Pukul batu angka dari yang TERKECIL ke terbesar",
	"balok": "Dorong semua peti ke lingkaran emas (pukul dari sisi belakangnya)",
	"kunci": "Temukan 3 kunci: tersembunyi di dalam pohon",
}
const PLATES := [Vector2(-4, -4), Vector2(4, -4), Vector2(0, 4)]
# Penjelasan tiap teka-teki: papan petunjuk di dunia dan popup info saat didekati. [judul, ringkas di papan, langkah..., tips]
const INFO := {
	"urutan": {"title": "Kristal Cahaya", "sign": "Ingat urutan cahaya,\nlalu pukul kristal\ndengan urutan sama",
		"steps": ["4 kristal berwarna mengelilingimu: merah, biru, kuning, hijau.", "Kristal akan menyala dan membesar satu per satu, sebanyak 5 kali.", "Hafalkan urutannya, lalu PUKUL kristal dengan urutan yang sama persis.", "Salah pukul? Urutan diulang dan kamu mulai dari kristal pertama."],
		"tip": "Sebut warnanya dalam hati: Merah, Biru, Kuning, Hijau."},
	"tuas": {"title": "Tuas Berantai", "sign": "Nyalakan SEMUA tuas\n(1 pukulan membalik\njuga tetangganya)",
		"steps": ["5 tuas mengelilingimu. Merah = mati, hijau = menyala.", "PUKUL satu tuas: tuas itu dan dua tetangganya (kiri dan kanan) berbalik.", "Tuas ujung bersambung dengan tuas di ujung lainnya, jadi melingkar.", "Selesai bila semua tuas hijau."],
		"tip": "Teka-teki ini selalu bisa diselesaikan. Coba pukul tuas yang berbeda satu per satu."},
	"angka": {"title": "Batu Angka", "sign": "Pukul batu angka dari\nyang TERKECIL ke\nyang terbesar",
		"steps": ["5 batu bertuliskan angka berbeda mengelilingimu.", "PUKUL batu mulai dari angka paling kecil, lalu naik ke yang lebih besar.", "Batu yang benar menyala hijau.", "Salah urutan? Semua batu padam dan kamu mulai lagi dari angka terkecil."],
		"tip": "Cari dulu angka terkecil, lalu urutkan di kepalamu sebelum memukul."},
	"balok": {"title": "Dorong Peti", "sign": "Dorong 3 peti ke\nlingkaran emas\n(pukul dari belakang)",
		"steps": ["3 peti kayu dan 3 lingkaran emas ada di lantai.", "PUKUL peti dari sisi BELAKANGNYA: peti terdorong 2 langkah menjauhi kamu.", "Peti berhenti bila bertabrakan dengan peti lain atau ujung peta.", "Selesai bila ketiga lingkaran terisi peti (lingkaran menyala hijau)."],
		"tip": "Berdirilah di sisi yang berlawanan dengan arah yang kamu inginkan. Peti tidak bisa ditarik."},
	"kunci": {"title": "Cari 3 Kunci", "sign": "3 kunci tersembunyi\ndi dalam pohon.\nTebang pohon-pohon!",
		"steps": ["Tiga kunci tersembunyi di dalam pohon-pohon di sekitar sini.", "TEBANG pohon (tahan SERANG): kadang kunci keluar. Pasti ketemu tiap 4 pohon.", "Papan atas menunjukkan kunci yang sudah kamu temukan (x/3).", "Kunci ketiga membuka gerbang ke peta berikutnya."],
		"tip": "Pohon emas dan pohon besar sama saja. Tebang yang paling dekat dulu."},
}


static func make(type: String, rng: RandomNumberGenerator) -> Dictionary:
	var p := {"type": type, "solved": false, "objects": [], "seq": [], "step": 0, "show": 0.0}
	match type:
		"urutan":
			for i in 4:
				p.objects.append({"id": i, "pos": Vector2.from_angle(-PI / 2 + i * TAU / 4) * 6.0, "v": i, "on": false})
			for i in 5:
				p.seq.append(rng.randi() % 4)
			p.show = 8.0
		"tuas":
			for i in 5:
				p.objects.append({"id": i, "pos": Vector2.from_angle(-PI / 2 + i * TAU / 5) * 6.0, "v": i, "on": true})
			# mulai dari semua menyala lalu diacak dengan pukulan yang sah: pasti bisa diselesaikan
			while p.objects.all(func(o): return o.on):
				for i in 4:
					_toggle(p, rng.randi() % 5)
		"angka":
			var numbers := []
			while numbers.size() < 5:
				var n := rng.randi_range(2, 99)
				if not n in numbers:
					numbers.append(n)
			for i in 5:
				p.objects.append({"id": i, "pos": Vector2.from_angle(-PI / 2 + i * TAU / 5) * 6.0, "v": numbers[i], "on": false})
			p.seq = numbers.duplicate()
			p.seq.sort()
		"balok":
			var starts := [Vector2(-4, 2), Vector2(4, 2), Vector2(-4, 4)]
			for i in 3:
				p.objects.append({"id": i, "pos": starts[i], "v": i, "on": false})
		"kunci":
			p.step = 0  # jumlah kunci ditemukan
	return p


# Pukul benda ke-i dari posisi `from`. Mengembalikan kejadian; kosong bila tidak berpengaruh.
static func use(p: Dictionary, i: int, from: Vector2) -> Array:
	if p.solved or i < 0 or i >= p.objects.size():
		return []
	var o: Dictionary = p.objects[i]
	var out := [{"e": "use", "id": i}]
	match p.type:
		"urutan":
			if p.seq[p.step] == o.v:
				p.step += 1
				o.on = true
				if p.step >= p.seq.size():
					p.solved = true
				else:
					p.show = 0.0
					for other in p.objects:
						other.on = other == o
			else:
				p.step = 0
				p.show = p.seq.size() * 1.0 + 3.0  # tunjukkan lagi
				for other in p.objects:
					other.on = false
				out.append({"e": "wrong"})
		"tuas":
			_toggle(p, i)
			p.solved = p.objects.all(func(x): return x.on)
		"angka":
			if o.on:
				return []
			if p.seq[p.step] == o.v:
				p.step += 1
				o.on = true
				p.solved = p.step >= p.seq.size()
			else:
				p.step = 0
				for other in p.objects:
					other.on = false
				out.append({"e": "wrong"})
		"balok":
			var away: Vector2 = o.pos - from
			var step := Vector2(signf(away.x), 0) if absf(away.x) > absf(away.y) else Vector2(0, signf(away.y))
			var to: Vector2 = (o.pos + step * 2.0).clamp(Vector2(-10, -10), Vector2(10, 10))
			if to == o.pos or p.objects.any(func(x): return x != o and x.pos == to):
				return []
			o.pos = to
			for other in p.objects:
				other.on = other.pos in PLATES
			p.solved = p.objects.all(func(x): return x.on)
	if p.solved:
		out.append({"e": "solved"})
	return out


static func _toggle(p: Dictionary, i: int) -> void:
	for k in [i - 1, i, i + 1]:
		var o: Dictionary = p.objects[posmod(k, p.objects.size())]
		o.on = not o.on


# Kristal mana yang sedang menyala saat urutan diperagakan (-1 = tidak ada).
static func flashing(p: Dictionary) -> int:
	if p.type != "urutan" or p.show <= 0.0 or p.solved:
		return -1
	var t: float = p.seq.size() * 1.0 + 1.0 - p.show
	if t < 0.0 or t >= p.seq.size() or fmod(t, 1.0) > 0.7:
		return -1
	return p.seq[int(t)]
