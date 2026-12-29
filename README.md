# Çatılar Arasında

![Ana menü](docs/ekran/menu.jpg)

Alain eve gitmek istiyor. Sokaklar kalabalık, o da çatılardan gidiyor. Yolda tuzaklar, bekçiler ve en sonda Bekçi Şefi var.

**Tür:** 2D aksiyon platform | **Platform:** Tarayıcı, Windows | **Motor:** Godot 4.7 | **Dil:** Türkçe

**[Oyunu itch.io'da oyna ya da indir](https://zumrenur-ozen.itch.io/catilar-arasinda)**

## Proje Hakkında

Çatılar Arasında, İstanbul Medipol Üniversitesi Oyun Programlama dersinin final projesi. Vizede üç bölümlü küçük bir platform oyunuydu. Finalde beş bölümü, hikâyesi ve şef dövüşü olan baştan sona oynanabilir bir oyuna dönüştü.

Oyun gün batımında başlıyor. Alain ilerledikçe hava kararıyor, fırtına çıkıyor ve yol son çatıda Bekçi Şefi'ne varıyor. İkisi eskiden arkadaştı. Neden küstükleri dövüş sırasında ortaya çıkıyor.

## Oynanış

- Her bölümün sonundaki kapıya ulaş.
- Dikenlerden, testerelerden ve bekçilerden kaç. Bekçilere vurabilir ya da üstlerinden atlayabilirsin.
- Üç kalbin var, her çarpma yarım kalp götürür. Yanan sokak lambaları doğuş noktandır.
- 2. bölümde koşu ayakkabısını, 3. bölümde şemsiyeyi bulursun. İkisi de yeni hareketler açar.
- 5. bölümde Bekçi Şefi peşinden koşar, durursan yakalar.
- Son çatıda şefle dövüşürsün. Yenilirsen üç kere yerden kalkabilirsin.

## Kontroller

| Tuş | Hareket |
|---|---|
| `A` / `D` ya da oklar | Yürü |
| `SPACE` | Zıpla, basılı tutunca daha yükseğe |
| `S` ya da aşağı ok | Eğil |
| `F` | Vur, üst üste basınca kombo |
| `S` + `F` | Yükselen tekme |
| `SHIFT` | Atıl (2. bölümde açılır) |
| `SHIFT` sonra `F` | Uçan diz |
| Havada `SPACE` basılı | Şemsiyeyle süzül (3. bölümde açılır) |
| Havada `F` | Şemsiye dalışı |
| `E` | Şemsiyeyle korun |
| `H` | Şef dövüşünde hamle listesi |
| `ESC` | Duraklat |
| `F11` | Tam ekran |

## Özellikler

- Beş bölüm ve üç aşamalı şef dövüşü
- Oyuncunun geçtiği yolu takip eden kovalamaca
- Fenerle arayan, görünce düdük çalıp koşan bekçiler
- Atılma, süzülme, kombo ve korunma hareketleri
- Tekrarlanan hamleyi tanıyıp karşılık veren şef
- Dövüşün içinde ilerleyen kısa hikâye sahneleri
- Yağmur, şimşek, ışık ve her bölüme özel renk tonu
- Otomatik kayıt, bölüm seçme, ses ayarları, kan ve parlama efektini kapatma

## Ekran Görüntüleri

| | |
|---|---|
| ![1. bölüm](docs/ekran/bolum1.jpg) 1. Gün Batımı | ![2. bölüm](docs/ekran/bolum2.jpg) 2. Nehir Kıyısı |
| ![3. bölüm](docs/ekran/bolum3.jpg) 3. Fırtına | ![4. bölüm](docs/ekran/bolum4.jpg) 4. Buhar Bacaları |
| ![5. bölüm](docs/ekran/bolum5.jpg) 5. Kovalamaca | ![Şef dövüşü](docs/ekran/sef1.jpg) Bekçi Şefi |
| ![Dövüş arası sahne](docs/ekran/sef2.jpg) Dövüş arasındaki konuşma | ![Ev](docs/ekran/ev.jpg) Eve varış |

## Kurulum ve Çalıştırma

**Oynamak için**

Tarayıcıda oynamak için [itch.io sayfasında](https://zumrenur-ozen.itch.io/catilar-arasinda) **Run game** düğmesine basmak yeterli. Windows'ta çalıştırmak için:

1. Oyunun Windows sürümünü aynı sayfadan indir.
2. Zip dosyasını bir klasöre çıkar.
3. `CatilarArasinda.exe` dosyasını aç.

**Projeyi Godot'da açmak için**

1. [Godot 4.7](https://godotengine.org/download) sürümünü indir. .NET sürümü gerekmez.
2. Bu depoyu indir: `Code > Download ZIP`.
3. Godot'da `Import` düğmesine bas ve `project.godot` dosyasını seç.
4. İlk açılışta dosyaların içe aktarılmasını bekle, sonra `F5` ile çalıştır.

## Teknolojiler

- Godot 4.7, GDScript
- `TileMapLayer` ile bölümler, `CharacterBody2D` ile karakterler
- `PointLight2D` ve `CanvasModulate` ile ışık, `Parallax2D` ile arka plan

| Klasör | İçerik |
|---|---|
| `Scenes/Levels` | Bölümler ve şef dövüşü |
| `Scenes/Prefabs` | Oyuncu, bekçi, tuzaklar, eşyalar |
| `Scenes/Arayuz` | Menü ve hikâye sahneleri |
| `Scripts` | Kodlar |
| `Assets` | Görseller, sesler, yazı tipi |

## Kaynaklar ve Krediler

| Kaynak | Sahibi | Lisans |
|---|---|---|
| Oyun tasarımı, karakter tasarımları ve çizimleri | Zümrenur Özen | Tüm hakları saklıdır, izinsiz kullanılamaz |
| Arka planlar, çatı eşyaları, hikâye görselleri, bazı hareket kareleri | Yapay zekâ ile üretildi | Bu oyun için hazırlandı |
| Müzikler ve yeni ses efektleri | Yapay zekâ yardımıyla kodla üretildi | Bu oyun için hazırlandı |
| [Platformer 2D Starter Kit](docs/lisanslar/starter-kit-mit.txt) | Games2Play Studios, Leon Oscar Kidando | MIT |
| Kalp ve karo görselleri | [Kenney](https://kenney.nl) | CC0 |
| Hasar, bölüm sonu ve diken sesleri | Başlangıç projesiyle geldi | MIT |
| [Oswald](Assets/Fonts/Oswald_OFL.txt) yazı tipi | The Oswald Project Authors | SIL OFL 1.1 |

Karakterler geliştirmekte olduğum başka bir projeden, izinle kullanıldı. Kodlamada ve metinlerde yapay zekâdan yardım aldım. Müzikte ilham: Massive Attack.

MIT lisansı sadece başlangıç projesinden gelen kısımlar için geçerlidir. Karakterleri ve çizimleri başka bir yerde kullanamazsınız.
