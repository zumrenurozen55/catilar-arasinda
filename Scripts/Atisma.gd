extends Node

# Dövüş sırasında ara sıra laf atışması. S şef, A Alain.
# Söylenen satır GameManager'da tutulur; yenilip tekrar girince aynı laflar baştan dönmez.

const Balon := preload("res://Scripts/KonusmaBalonu.gd")

# Genel laflar, hepsi bitince yeniden karışır
const SOZLER := {
	"basla": [
		[["S", "Bu gece bitiyor, Alain."], ["A", "Her gece öyle diyorsun."]],
		[["A", "Yine mi sen?"], ["S", "Yine ben."]],
		[["S", "Çatıdan in."], ["A", "Yol buradan geçiyor."]],
	],
	"ruya": [
		[["S", "Bu sefer rüya değil."], ["A", "Göreceğiz."]],
		[["S", "Bu sefer düşme."], ["A", "Bu sefer vurma."]],
	],
	"tekrar": [
		[["S", "Geri geleceğini biliyordum."]],
		[["S", "Dinlenseydin biraz."], ["A", "Sen yorgun görünüyorsun."]],
		[["S", "Neden vazgeçmiyorsun?"], ["A", "Sen neden vazgeçmiyorsun?"]],
		[["A", "Nerede kalmıştık?"], ["S", "Yerdeydin."]],
		[["S", "İnat ediyorsun."], ["A", "Senden öğrendim."]],
	],
	"alain_yedi": [
		[["S", "Bu kadar mı?"]],
		[["S", "Daha bitmedi."]],
		[["S", "Yavaşladın."], ["A", "Isınıyorum."]],
		[["S", "Şemsiye yağmur içindir."]],
		[["S", "Uyarmıştım."]],
		[["A", "Bu gömlek yeniydi."]],
	],
	"sef_yedi": [
		[["A", "Bunu da rapora yaz."]],
		[["S", "Ceketimi kırıştırdın."], ["A", "Faturasını yolla."]],
		[["A", "Fenerin pili mi bitti?"]],
		[["S", "Şanslıydın."], ["A", "Üç kere üst üste mi?"]],
		[["S", "Bunu saymıyorum."], ["A", "Ben sayıyorum."]],
		[["A", "Emekliliğe ne kadar kaldı?"]],
	],
	"kor": [
		[["S", "Gözünü kaçırma."]],
		[["A", "Şu feneri indir!"]],
		[["S", "Eğilmeyi unuttun."]],
	],
	"tuttu": [
		[["S", "Yakaladım."]],
		[["S", "Bu sefer kaçmak yok."]],
		[["A", "Yakamı bırak."]],
		[["A", "Hep bu kadar yakından mı konuşursun?"]],
		[["S", "Çırpınma."]],
	],
	"kurtuldu": [
		[["A", "Daha sıkı tutacaktın."]],
		[["S", "Geri gel buraya!"]],
		[["A", "Bir düğme borcun var."]],
	],
	"firlatti": [
		[["S", "Çatımdan in."]],
		[["A", "Kapıyı gösterseydin yeterdi."]],
		[["S", "Bir daha gelme."]],
	],
	"kol": [
		[["S", "Bu sefer başka tutuyorum."], ["A", "Fark ettim."]],
		[["S", "Kıpırdama."], ["A", "Olmaz."]],
		[["A", "Kolum lazım bana."], ["S", "Uslu dursaydın."]],
		[["S", "Bitti, Alain."], ["A", "Daha değil."]],
	],
	"dirsek": [
		[["A", "Kaburgana selam."]],
		[["A", "Arkamda durma."]],
		[["S", "Öğreniyorsun."], ["A", "Mecburen."]],
	],
	"tereddut": [
		[["S", "Dur artık. Yeter."], ["A", "Ben iyiyim."]],
		[["S", "Neden hâlâ ayaktasın?"], ["A", "Sen neden durdun?"]],
		[["S", "Otur. Kimse görmez."], ["A", "Ben görürüm."]],
	],
	"garip": [
		[["S", "Neden vurmuyorsun?"], ["A", "Dinleniyorum."]],
		[["S", "Ne bekliyorsun?"], ["A", "Seni."]],
		[["S", "Bir şey mi planlıyorsun?"], ["A", "Belki."]],
		[["S", "Alain? İyi misin?"], ["A", "Endişelendin mi?"], ["S", "Hayır."]],
	],
	"sabir": [
		[["S", "Benimle oynama!"]],
		[["S", "Vur dedim sana!"], ["A", "Emir mi bu?"]],
		[["S", "Yeter. Ben başlıyorum."]],
		[["S", "Beni ciddiye al!"]],
	],
	"asama2": [
		[["S", "Seni karanlıkta da bulurum."], ["A", "Bulursun, biliyorum."]],
		[["S", "Şimdi beni gör bakalım."], ["A", "Sesin yetiyor."]],
	],
	"asama3": [
		[["S", "Yeter artık!"], ["A", "Sonunda bir duygu."]],
		[["S", "Düş artık!"], ["A", "Önce sen."]],
	],
	"bos": [
		[["A", "Başka işin yok mu senin?"], ["S", "Benim işim sensin."]],
		[["S", "Teslim ol."], ["A", "Önce sen."]],
		[["A", "Kaç gecedir uyumuyorsun?"], ["S", "Seni göreli."]],
		[["S", "Nöbetim sabaha kadar."], ["A", "Benim de acelem yok."]],
		[["A", "Saat kaç?"], ["S", "O saat yıllardır durdu."]],
		[["S", "Üşüteceksin."], ["A", "Şemsiyem var."]],
	],
}

# Oyuncunun oynayışına göre çıkanlar. Her biri bir kere söylenir
const DURUM := {
	"cok_Yumruk": [
		[["S", "Hep aynı yumruklar."], ["A", "Hep aynı surat."]],
		[["S", "Başka bir şey bilmiyor musun?"], ["A", "Bu yetiyor."]],
	],
	"cok_Tekme": [
		[["S", "Yine mi o tekme?"], ["A", "Yine mi yedin?"]],
		[["S", "Ayağını yere bas."]],
	],
	"cok_Dalis": [
		[["S", "Tepeme atlamayı bırak!"], ["A", "Yukarı bakmayı öğren."]],
		[["S", "O şemsiyeyi kıracağım."]],
	],
	"cok_UcanDiz": [
		[["S", "Dizinle konuşma benimle."]],
		[["S", "Hep koşarak geliyorsun."], ["A", "Beklemeyi sevmem."]],
	],
	"cok_Korunma": [
		[["S", "Çık o şemsiyenin arkasından."], ["A", "Yağmur dinince."]],
		[["S", "Saklanıyorsun."], ["A", "Bekliyorum."]],
	],
	"karsilik": [
		[["A", "Bunu bekliyordum."]],
		[["S", "Bunu nasıl yaptın?"], ["A", "Seni izleyerek."]],
		[["A", "Hep aynı yerden vuruyorsun."]],
	],
	"kaciyor": [
		[["S", "Kaçacak çatı kalmadı."], ["A", "Manzaraya bakıyordum."]],
		[["S", "Uzaktan mı bakacaksın?"]],
		[["S", "Korktun mu?"], ["A", "Nefes alıyorum."]],
	],
	"hasarsiz": [
		[["S", "Bu gece hızlısın."], ["A", "Sen yavaşsın."]],
		[["S", "Dur da vurayım!"], ["A", "Güzel teklif."]],
	],
	"kil_payi": [
		[["A", "Az kaldı."]],
		[["S", "Dur bir yerinde!"], ["A", "Neden?"]],
	],
	# aynı şeyi çok yapınca şef ezberler
	"tanidi_Dalis": [
		[["S", "Yine yukarıdan. Biliyordum."], ["A", "Bir daha deneriz."]],
		[["S", "Gölgen senden önce iniyor."]],
	],
	"tanidi_Tekme": [
		[["S", "O tekmeyi ezberledim."], ["A", "Yenisini öğrenirim."]],
	],
	"tanidi_UcanDiz": [
		[["S", "Atılır, sonra diz. Hep böyle."], ["A", "Saydın mı?"], ["S", "İşim bu."]],
	],
	"tanidi_Korunma": [
		[["S", "Şemsiyeyi hep erken açıyorsun."], ["A", "Hep aynı yere bakıyorsun."]],
	],
	"tanidi_Yumruk": [
		[["S", "Sağ, sol, şemsiye. Sıradaki ne?"], ["A", "Sürpriz."]],
	],
	"baca": [		[["S", "O baca yüz yıllıktı."], ["A", "Yıkan sensin."]],
		[["A", "Bunu da rapora yazarsın."], ["S", "Sus."]],
		[["A", "Baca hep oradaydı."]],
	],
	"yildirim": [
		[["A", "Gökyüzü de benden yana."]],
		[["A", "Elinde metal fener, yağmurda. Şaşırmadım."], ["S", "Kapa çeneni."]],
	],
	"can_az": [
		[["S", "Ayakta zor duruyorsun."], ["A", "Duruyorum ya."]],
		[["S", "Bırak artık, Alain."], ["A", "Olmaz."]],
		[["A", "Bir şeyim yok."], ["S", "Sormadım."]],
	],
	"kalp": [
		[["S", "Onu nereden buldun?"], ["A", "Çatı bana iyi bakıyor."]],
		[["S", "Bu hile."], ["A", "Fener neydi peki?"]],
	],
	# şef onu kalbin üstüne fırlatırsa
	"kalbe_firlatti": [
		[["A", "Sağ ol, tam üstüne attın."], ["S", "Kazaydı."]],
		[["A", "Bana mı yardım ediyorsun?"], ["S", "Saçmalama."]],
		[["S", "Oraya atmak istememiştim."], ["A", "Tabii."]],
	],
	# yerden kalkınca, son yenilgiye göre
	"kalk_vurus": [[["S", "Fenere bu kadar yaklaşma."], ["A", "Sen indir, ben yaklaşmam."]]],
	"kalk_hucum": [[["S", "Önümden çekilmeyi öğrendin mi?"], ["A", "Duvara sor."]]],
	"kalk_sicrama": [[["S", "Bu sefer yukarı bak."]]],
	"kalk_dalga": [[["S", "Yer sallanınca zıplanır, Alain."], ["A", "Not aldım."]]],
	"kalk_yildirim": [[["S", "O yıldırımı ben göndermedim."], ["A", "Yazık, övünebilirdin."]]],
	"kalk_firlatma": [[["A", "Bu sefer yakama uzanma."], ["S", "Bu sefer yaklaşma."]]],
	"kalk_az": [
		[["S", "Az kalmıştı."], ["A", "Biliyorum. Sen de biliyorsun."]],
		[["A", "Nefes nefeseydin."], ["S", "Yağmurdandır."]],
	],
	"kalk_erken": [[["S", "Bu kadar çabuk mu?"], ["A", "Isınma turuydu."]]],
	"kalk_cok": [
		[["S", "Kaçıncı bu?"], ["A", "Saymayı bıraktım."], ["S", "Ben bırakmadım."]],
		[["S", "İkimiz de yorulduk."], ["A", "Önce sen otur."]],
		[["S", "Sabah oluyor, Alain."], ["A", "Daha var."]],
	],
	"kalk_Dalis": [[["S", "Yine havadan mı geleceksin?"], ["A", "Söylersem sürprizi kaçar."]]],
	"kalk_Tekme": [[["S", "Çenem hâlâ ağrıyor."], ["A", "Güzel."]]],
	"kalk_UcanDiz": [[["S", "Koşarak gelme bu sefer."]]],
	"kalk_Korunma": [[["S", "Şemsiyen delinmedi mi daha?"], ["A", "Sağlam mal."]]],
}

# Alain baygınken şefin söylediği, sonra da kalkınca buna gelen cevap
const PISMAN := {
	"genel": [
		["İşim bu, Alain. Keşke olmasaydı.", [["A", "Bırak o zaman işini."]]],
		["Kalkma. Bu sefer kalkma.", [["S", "Kalkma demiştim."], ["A", "Duymadım."]]],
		["Neden hiç durmuyorsun ki...", [["A", "Durursam sen kazanırsın."]]],
		["Rapora adını yazmayacağım.", [["A", "Adımı yaz. Doğru yaz ama."]]],
		["Bir kere de beni dinleseydin.", [["A", "Dinledim. Beğenmedim."]]],
		["Bu gece burada bitsin.", [["A", "Bitmedi."], ["S", "Tahmin etmiştim."]]],
	],
	"az": [
		["Az kalsın orada ben yatıyordum.", [["A", "Sıra sende."]]],
		["Dizlerim titriyor. İyi ki görmedin.", [["S", "Ne kadarını duydun?"], ["A", "Hepsini."]]],
	],
	"cok": [
		["Kaçıncı oldu bu... Saymak istemiyorum.", [["A", "Ben sayıyorum. Az kaldı."]]],
		["Yarın gece yine geleceksin, değil mi?", [["A", "Yarını beklemem."]]],
		["Ben de yoruldum, Alain.", [["A", "Belli oluyor."]]],
	],
	"firlatma": [["Fazla sert attım.", [["A", "Daha sertini gördüm."]]]],
	"hucum": [["Çekilirsin sanmıştım.", [["A", "Ben de durursun sanmıştım."]]]],
}
# Alain son denemede kalkamayınca şefin söyledikleri
const SON_SOZLER := [
	["Alain.", "Kalk."],
	["Bu sefer de kalkarsın sandım.", "Hep kalkardın."],
	["Nöbet bitti.", "Duydun mu? Bitti."],
]
# bir dövüşte aynı hamleyi kaç kere yapınca şef fark eder
const FARK_ESIGI := {"Yumruk": 10, "Tekme": 3, "Dalis": 3, "UcanDiz": 3, "Korunma": 4}

var oyuncu
var sef
var katman : CanvasLayer
var hafiza : Dictionary = GameManager.dovus_hafiza
var bekle := 0.0
var bos_bekle := 14.0
var balon : Control
var sus := false
var sayac := {}       # bu dövüşte hangi hamle kaç kere tuttu
var fark_edildi := {} # aynı dövüşte bir kere söylenenler
var vurmadan := 0.0
var sira := 0          # yarıda kesilen konuşma yenisinin balonunu kapatmasın

func _process(delta):
	bekle -= delta
	bos_bekle -= delta
	if not oyuncu.movement_enabled:
		return
	vurmadan += delta
	if vurmadan > 9.0 and absf(sef.global_position.x - oyuncu.global_position.x) > 380.0:
		fark_et("kaciyor")
	if bos_bekle <= 0.0 and sef.durum in [sef.DUR, sef.YURU]:
		bos_bekle = randf_range(16.0, 24.0)
		konus("bos")

# Söylenmemiş bir satır verir. Duruma bağlı olanlar bitince boş döner
func sec(olay : String) -> Array:
	var kalan : Dictionary = hafiza.get_or_add("kalan", {})
	var son : Dictionary = hafiza.get_or_add("son", {})
	var tek := not SOZLER.has(olay)
	if not kalan.has(olay) or (kalan[olay].is_empty() and not tek):
		kalan[olay] = _liste(olay).duplicate()
		kalan[olay].shuffle()
		# yeniden karışınca az önceki satır üst üste gelmesin
		if kalan[olay].size() > 1 and kalan[olay].back() == son.get(olay):
			kalan[olay].push_front(kalan[olay].pop_back())
	if kalan[olay].is_empty():
		return []
	son[olay] = kalan[olay].pop_back()
	return son[olay]

func _liste(olay : String) -> Array:
	if olay == "son_sozler":
		return SON_SOZLER
	if olay.begins_with("p_"):
		return PISMAN[olay.trim_prefix("p_")]
	return SOZLER[olay] if SOZLER.has(olay) else DURUM.get(olay, [])

func _mesgul(onemli := false) -> bool:
	return sus or is_instance_valid(balon) or (bekle > 0.0 and not onemli)

# onemli olanlar beklemeden, diğerleri ara sıra çıkar
func konus(olay : String, sans : float = 1.0, onemli := false):
	if _mesgul(onemli) or randf() > sans:
		return
	replik(sec(olay))

func replik(sozler : Array):
	if sozler.is_empty():
		return
	bekle = randf_range(7.0, 11.0)
	sira += 1
	var benim := sira
	for s in sozler:
		if sus:
			return
		_soyle(s[0], s[1])
		await get_tree().create_timer(1.3 + s[1].length() * 0.035, false).timeout
		if benim != sira:
			return
		_kapat()

# Bir dövüşte bir kere. O an konuşan varsa sonraki sefere kalır
func fark_et(olay : String):
	if fark_edildi.has(olay) or _mesgul():
		return
	fark_edildi[olay] = true
	replik(sec(olay))

func say(ad : String):
	if ad != "Korunma":
		vurmadan = 0.0
	sayac[ad] = sayac.get(ad, 0) + 1
	# şef bunu yenilip tekrar başlayınca da hatırlar
	var toplam : Dictionary = hafiza.get_or_add("toplam", {})
	toplam[ad] = toplam.get(ad, 0) + 1
	if sayac[ad] >= FARK_ESIGI[ad]:
		fark_et("cok_" + ad)

# En çok yaptığı hamle, eşiğe göre
func _sevdigi() -> String:
	var en := ""
	var oran := 0.6
	for ad in sayac:
		if float(sayac[ad]) / FARK_ESIGI[ad] > oran:
			oran = float(sayac[ad]) / FARK_ESIGI[ad]
			en = ad
	return en

func yenilgiyi_yaz(neden : String):
	hafiza.neden = neden
	hafiza.sef_orani = float(sef.can) / sef.tam_can
	hafiza.sevdigi = _sevdigi()
	hafiza.cevap = []

# Alain baygınken: önce duruma uyan, yoksa genel sözlerden biri
func pisman_sozu() -> String:
	var uygun : Array[String] = []
	if hafiza.sef_orani <= 0.3:
		uygun.append("p_az")
	if GameManager.sef_yenilgisi >= 2:
		uygun.append("p_cok")
	if PISMAN.has(hafiza.neden):
		uygun.append("p_" + hafiza.neden)
	uygun.shuffle()
	if randf() < 0.35:
		uygun.push_front("p_genel")
	uygun.append("p_genel")
	for olay in uygun:
		var s := sec(olay)
		if not s.is_empty():
			hafiza.cevap = s[1]
			return s[0]
	# hepsi söylendiyse genel olanlar baştan karışır
	hafiza.kalan.erase("p_genel")
	var g := sec("p_genel")
	hafiza.cevap = g[1]
	return g[0]

func son_sozler() -> Array:
	var s := sec("son_sozler")
	if s.is_empty():
		hafiza.kalan.erase("son_sozler")
		s = sec("son_sozler")
	return s

# Yerden kalkınca: şefi duyduysa ona cevap verir, geçtiyse dövüşün nasıl bittiği konuşulur
func kalkis_sozleri() -> Array:
	var cevap : Array = hafiza.get("cevap", [])
	hafiza.cevap = []
	if not cevap.is_empty():
		return cevap
	var uygun : Array[String] = ["kalk_" + hafiza.get("neden", ""), "kalk_" + hafiza.get("sevdigi", "")]
	if hafiza.get("sef_orani", 0.5) <= 0.3:
		uygun.append("kalk_az")
	elif hafiza.get("sef_orani", 0.5) >= 0.8:
		uygun.append("kalk_erken")
	if GameManager.sef_yenilgisi >= 3:
		uygun.append("kalk_cok")
	uygun.shuffle()
	for olay in uygun:
		var s := sec(olay)
		if not s.is_empty():
			return s
	return sec("tekrar")
func _soyle(kim : String, metin : String):
	_kapat()
	balon = Balon.new()
	katman.add_child(balon)
	if kim == "S":
		balon.kur(sef, 138.0, metin, Color(0.27, 0.31, 0.18))
	else:
		balon.kur(oyuncu, 126.0, metin, Color(0.5, 0.07, 0.2))

func _kapat():
	if is_instance_valid(balon):
		balon.kapan()
	balon = null

# sahne içinde tek cümle, sıra beklemez
func sahne_sozu(kim : String, metin : String, sn : float):
	sira += 1
	var benim := sira
	_soyle(kim, metin)
	await get_tree().create_timer(sn, false).timeout
	if benim == sira:
		_kapat()

func kes():
	sira += 1
	_kapat()

func bitir():
	sus = true
	_kapat()