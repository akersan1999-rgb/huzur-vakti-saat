import 'dart:async';
import 'dart:convert';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
import 'package:http/http.dart' as http;
import 'package:intl/intl.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  WidgetsFlutterBinding.ensureInitialized();
  runApp(const HuzurVaktiSaatApp());
}

class HuzurVaktiSaatApp extends StatelessWidget {
  const HuzurVaktiSaatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Huzur Vakti Saat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData.dark().copyWith(
        scaffoldBackgroundColor: const Color(0xFF000000),
        colorScheme: const ColorScheme.dark(
          primary: Color(0xFF5EEAD4),
          secondary: Color(0xFFF0C75E),
          surface: Color(0xFF0A1B16),
        ),
      ),
      home: const SaatAnaEkrani(),
    );
  }
}

class _Sehir {
  final String ad;
  final double lat;
  final double lng;
  const _Sehir(this.ad, this.lat, this.lng);
}

class SaatAnaEkrani extends StatefulWidget {
  const SaatAnaEkrani({super.key});

  @override
  State<SaatAnaEkrani> createState() => _SaatAnaEkraniState();
}

class _SaatAnaEkraniState extends State<SaatAnaEkrani> {
  // 81 İl + Bandırma (alfabetik ve Bandırma başa sabit)
  static const _sehirler = [
    _Sehir('Bandırma', 40.3522, 27.9767),
    _Sehir('Adana', 37.0000, 35.3213),
    _Sehir('Adıyaman', 37.7648, 38.2786),
    _Sehir('Afyonkarahisar', 38.7507, 30.5567),
    _Sehir('Ağrı', 39.7191, 43.0503),
    _Sehir('Aksaray', 38.3687, 34.0370),
    _Sehir('Amasya', 40.6499, 35.8353),
    _Sehir('Ankara', 39.9334, 32.8597),
    _Sehir('Antalya', 36.8969, 30.7133),
    _Sehir('Ardahan', 41.1105, 42.7022),
    _Sehir('Artvin', 41.1828, 41.8183),
    _Sehir('Aydın', 37.8560, 27.8416),
    _Sehir('Balıkesir', 39.6484, 27.8826),
    _Sehir('Bartın', 41.6344, 32.3375),
    _Sehir('Batman', 37.8812, 41.1351),
    _Sehir('Bayburt', 40.2552, 40.2249),
    _Sehir('Bilecik', 40.1451, 29.9799),
    _Sehir('Bingöl', 38.8855, 40.4966),
    _Sehir('Bitlis', 38.4006, 42.1095),
    _Sehir('Bolu', 40.7392, 31.6089),
    _Sehir('Burdur', 37.7203, 30.2908),
    _Sehir('Bursa', 40.1885, 29.0610),
    _Sehir('Çanakkale', 40.1553, 26.4142),
    _Sehir('Çankırı', 40.6013, 33.6134),
    _Sehir('Çorum', 40.5506, 34.9556),
    _Sehir('Denizli', 37.7765, 29.0864),
    _Sehir('Diyarbakır', 37.9144, 40.2306),
    _Sehir('Düzce', 40.8438, 31.1565),
    _Sehir('Edirne', 41.6771, 26.5557),
    _Sehir('Elazığ', 38.6810, 39.2264),
    _Sehir('Erzincan', 39.7500, 39.5000),
    _Sehir('Erzurum', 39.9043, 41.2679),
    _Sehir('Eskişehir', 39.7767, 30.5206),
    _Sehir('Gaziantep', 37.0662, 37.3833),
    _Sehir('Giresun', 40.9128, 38.3895),
    _Sehir('Gümüşhane', 40.4603, 39.4814),
    _Sehir('Hakkâri', 37.5833, 43.7333),
    _Sehir('Hatay', 36.2028, 36.1604),
    _Sehir('Iğdır', 39.9167, 44.0333),
    _Sehir('Isparta', 37.7648, 30.5566),
    _Sehir('İstanbul', 41.0082, 28.9784),
    _Sehir('İzmir', 38.4237, 27.1428),
    _Sehir('Kahramanmaraş', 37.5858, 36.9371),
    _Sehir('Karabük', 41.2061, 32.6204),
    _Sehir('Karaman', 37.1759, 33.2287),
    _Sehir('Kars', 40.6167, 43.1000),
    _Sehir('Kastamonu', 41.3887, 33.7827),
    _Sehir('Kayseri', 38.7312, 35.4787),
    _Sehir('Kırıkkale', 39.8468, 33.5153),
    _Sehir('Kırklareli', 41.7333, 27.2167),
    _Sehir('Kırşehir', 39.1425, 34.1709),
    _Sehir('Kilis', 36.7184, 37.1212),
    _Sehir('Kocaeli', 40.7654, 29.9408),
    _Sehir('Konya', 37.8746, 32.4932),
    _Sehir('Kütahya', 39.4167, 29.9833),
    _Sehir('Malatya', 38.3552, 38.3095),
    _Sehir('Manisa', 38.6191, 27.4289),
    _Sehir('Mardin', 37.3212, 40.7245),
    _Sehir('Mersin', 36.8121, 34.6415),
    _Sehir('Muğla', 37.2153, 28.3636),
    _Sehir('Muş', 38.7432, 41.5064),
    _Sehir('Nevşehir', 38.6244, 34.7239),
    _Sehir('Niğde', 37.9667, 34.6833),
    _Sehir('Ordu', 40.9839, 37.8764),
    _Sehir('Osmaniye', 37.0742, 36.2478),
    _Sehir('Rize', 41.0201, 40.5234),
    _Sehir('Sakarya', 40.7569, 30.3783),
    _Sehir('Samsun', 41.2867, 36.3300),
    _Sehir('Şanlıurfa', 37.1591, 38.7969),
    _Sehir('Siirt', 37.9333, 41.9500),
    _Sehir('Sinop', 42.0231, 35.1531),
    _Sehir('Şırnak', 37.5164, 42.4611),
    _Sehir('Sivas', 39.7477, 37.0179),
    _Sehir('Tekirdağ', 40.9833, 27.5167),
    _Sehir('Tokat', 40.3167, 36.5500),
    _Sehir('Trabzon', 41.0027, 39.7168),
    _Sehir('Tunceli', 39.1079, 39.5401),
    _Sehir('Uşak', 38.6823, 29.4082),
    _Sehir('Van', 38.4891, 43.4089),
    _Sehir('Yalova', 40.6500, 29.2667),
    _Sehir('Yozgat', 39.8181, 34.8147),
    _Sehir('Zonguldak', 41.4564, 31.7987),
  ];

  static const _zikirler = [
    ('Sübhânallah', 33),
    ('Elhamdülillah', 33),
    ('Allâhü Ekber', 33),
    ('Lâ ilâhe illallâh', 99),
    ('Estağfirullah', 100),
  ];

  static const _kisaDualar = [
    (
      'Sübhâneke',
      'Sübhânekellâhümme ve bi hamdik ve tebârakesmük ve teâlâ ceddük ve lâ ilâhe ğayrük.'
    ),
    (
      'Ettehiyyâtü',
      'Ettehiyyâtü lillâhi vessalevâtü vettayyibât. Esselâmü aleyke eyyühennebiyyü ve rahmetullâhi ve berekâtüh...'
    ),
    (
      'Rabbenâ Âtinâ',
      'Rabbenâ âtinâ fiddünyâ haseneten ve fil-âhireti haseneten ve kınâ azâbennâr.'
    ),
    (
      'Âyetel Kürsî (Başlangıç)',
      'Allâhü lâ ilâhe illâ hüvel hayyül kayyûm, lâ te\'huzühû sinetün ve lâ nevm...'
    ),
    (
      '32 Farz Özeti',
      'İman (6) • İslam (5) • Namaz (12) • Abdest (4) • Gusül (3) • Teyemmüm (2) = 32 Farz.'
    ),
  ];

  // 0: Kadran, 1: Vakitler, 2: Zikir, 3: Kıble, 4: Dualar, 5: Şehir Seç
  int _sekme = 0;
  int _sehirIdx = 0;
  int _zikirIdx = 0;
  int _zikirSayac = 0;
  int _kadranModeli = 0; // 0: Zümrüt Dijital, 1: Osmanlı Analog, 2: Gece Safir, 3: Altın Büyük
  static const _kadranAdlari = [
    'Zümrüt Dijital',
    'Osmanlı Analog',
    'Gece Safir',
    'Altın Büyük',
  ];
  final Set<String> _kilinanlar = {};
  DateTime _simdi = DateTime.now();
  Timer? _timer;
  static const int _mevcutWatchBuild = 3;
  static const String _versionUrl =
      'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/version.json';
  bool _oncekiHizali = false;
  String? _yeniSurumBilgi;

  @override
  void initState() {
    super.initState();
    _yukle();
    _guncellemeKontrol();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _simdi = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    super.dispose();
  }

  Future<void> _yukle() async {
    try {
    final prefs = await SharedPreferences.getInstance();
    final bugun = DateFormat('yyyy-MM-dd').format(DateTime.now());
    final savedName = prefs.getString('wear_sehir_adi');
    int idx = prefs.getInt('wear_sehir_idx') ?? 0;
    if (savedName != null && savedName.isNotEmpty) {
      final found = _sehirler.indexWhere((s) => s.ad == savedName);
      if (found >= 0) idx = found;
    }
    if (mounted) {
      setState(() {
        _sehirIdx = idx.clamp(0, _sehirler.length - 1);
        _zikirSayac = prefs.getInt('wear_zikir') ?? 0;
        _zikirIdx = (prefs.getInt('wear_zikir_idx') ?? 0)
            .clamp(0, _zikirler.length - 1);
        _kilinanlar
          ..clear()
          ..addAll(prefs.getStringList('wear_namaz_$bugun') ?? []);
      });
    }
    } catch (_) {}
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    final bugun = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await prefs.setInt('wear_sehir_idx', _sehirIdx);
    await prefs.setString('wear_sehir_adi', _sehirler[_sehirIdx].ad);
    await prefs.setInt('wear_zikir', _zikirSayac);
    await prefs.setInt('wear_zikir_idx', _zikirIdx);
    await prefs.setStringList('wear_namaz_$bugun', _kilinanlar.toList());
  }

  Future<void> _guncellemeKontrol() async {
    try {
      final res = await http
          .get(Uri.parse('$_versionUrl?t=${DateTime.now().millisecondsSinceEpoch}'))
          .timeout(const Duration(seconds: 6));
      if (res.statusCode == 200) {
        final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
        final uzakBuild = int.tryParse('${data['watchBuild'] ?? 0}') ?? 0;
        final uzakSurum = (data['watchVersion'] ?? '').toString();
        if (uzakBuild > _mevcutWatchBuild && uzakSurum.isNotEmpty && mounted) {
          setState(() => _yeniSurumBilgi = 'v$uzakSurum');
        }
      }
    } catch (_) {
      // Çevrimdışıysa sessizce devam et
    }
  }

  PrayerTimes _vakitleriHesapla() {
    final s = _sehirler[_sehirIdx];
    final params = CalculationMethod.turkey.getParameters();
    params.madhab = Madhab.shafi;
    return PrayerTimes.today(Coordinates(s.lat, s.lng), params);
  }

  String _vakitAd(Prayer p) {
    switch (p) {
      case Prayer.fajr:
        return 'İmsak';
      case Prayer.sunrise:
        return 'Güneş';
      case Prayer.dhuhr:
        return 'Öğle';
      case Prayer.asr:
        return 'İkindi';
      case Prayer.maghrib:
        return 'Akşam';
      case Prayer.isha:
        return 'Yatsı';
      case Prayer.none:
        return 'İmsak';
    }
  }

  @override
  Widget build(BuildContext context) {
    final s = _sehirler[_sehirIdx];
    final vakitler = _vakitleriHesapla();
    final kible = Qibla(Coordinates(s.lat, s.lng)).direction;

    // Yatay kaydırma (PageView) kullanmıyoruz — Wear OS geri/çıkış hareketiyle çakışmaz!
    // Tüm geçişler dikey kaydırma ve alt/üst pill butonlarla güvenle yapılır.
    Widget aktifIcerik;
    switch (_sekme) {
      case 1:
        aktifIcerik = _vakitlerSayfasi(s, vakitler);
        break;
      case 2:
        aktifIcerik = _zikirSayfasi();
        break;
      case 3:
        aktifIcerik = _kibleSayfasi(kible);
        break;
      case 4:
        aktifIcerik = _dualarSayfasi();
        break;
      case 5:
        aktifIcerik = _sehirSecSayfasi();
        break;
      default:
        aktifIcerik = _kadranSayfasi(s, vakitler);
    }

    return Scaffold(
      backgroundColor: Colors.black,
      body: aktifIcerik,
    );
  }

  Widget _ustGeriButonu(String baslik) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 6),
      child: Center(
        child: GestureDetector(
          onTap: () {
            HapticFeedback.selectionClick();
            setState(() => _sekme = 0);
          },
          child: Container(
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
            decoration: BoxDecoration(
              color: const Color(0xFF102A22),
              borderRadius: BorderRadius.circular(14),
              border: Border.all(
                color: const Color(0xFFF0C75E).withValues(alpha: 0.45),
              ),
            ),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Icon(
                  Icons.arrow_back_ios_new_rounded,
                  size: 11,
                  color: Color(0xFFF0C75E),
                ),
                const SizedBox(width: 4),
                Text(
                  baslik,
                  style: const TextStyle(
                    color: Color(0xFFF0C75E),
                    fontSize: 11,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _miniMenuButon(IconData ikon, String etiket, int hedefSekme) {
    return GestureDetector(
      onTap: () {
        HapticFeedback.selectionClick();
        setState(() => _sekme = hedefSekme);
      },
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
        decoration: BoxDecoration(
          gradient: const LinearGradient(
            colors: [Color(0xFF0F352B), Color(0xFF082019)],
          ),
          borderRadius: BorderRadius.circular(12),
          border: Border.all(color: const Color(0xFFE5C158).withValues(alpha: 0.35)),
        ),
        child: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(ikon, size: 12, color: const Color(0xFFE5C158)),
            const SizedBox(width: 3),
            Text(
              etiket,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 10,
                fontWeight: FontWeight.w600,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kadranSayfasi(_Sehir s, PrayerTimes v) {
    final siradaki = v.nextPrayer();
    DateTime? hedef = v.timeForPrayer(siradaki);
    String hedefAd = _vakitAd(siradaki);
    if (hedef == null) {
      final params = CalculationMethod.turkey.getParameters()
        ..madhab = Madhab.shafi;
      final yarin = PrayerTimes(
        Coordinates(s.lat, s.lng),
        DateComponents.from(_simdi.add(const Duration(days: 1))),
        params,
      );
      hedef = yarin.fajr;
      hedefAd = 'İmsak';
    }
    final kalan = hedef.difference(_simdi);
    final h = kalan.inHours.clamp(0, 23).toString().padLeft(2, '0');
    final m = (kalan.inMinutes % 60).clamp(0, 59).toString().padLeft(2, '0');
    final sec = (kalan.inSeconds % 60).clamp(0, 59).toString().padLeft(2, '0');
    final oran = 1.0 - (kalan.inSeconds / (6 * 3600)).clamp(0.0, 1.0);

    return CustomPaint(
      painter: _HalkaPainter(oran: oran),
      child: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              // Şehir seçici hap (tam 81 il listesini açar)
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _sekme = 5);
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E382D),
                    borderRadius: BorderRadius.circular(14),
                    border: Border.all(
                      color: const Color(0xFF5EEAD4).withValues(alpha: 0.4),
                    ),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      const Icon(
                        Icons.location_on_rounded,
                        size: 11,
                        color: Color(0xFF5EEAD4),
                      ),
                      const SizedBox(width: 3),
                      Text(
                        s.ad,
                        style: const TextStyle(
                          color: Color(0xFF7CE8C4),
                          fontSize: 11,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                      const Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: 13,
                        color: Color(0xFF7CE8C4),
                      ),
                    ],
                  ),
                ),
              ),
              const SizedBox(height: 4),
              GestureDetector(
                onTap: () async {
                  HapticFeedback.selectionClick();
                  final yeni = (_kadranModeli + 1) % _kadranAdlari.length;
                  setState(() => _kadranModeli = yeni);
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setInt('wear_kadran_modeli', yeni);
                },
                child: _kadranModeli == 1
                    ? SizedBox(
                        width: 82,
                        height: 82,
                        child: CustomPaint(
                          painter: _AnalogSaatPainter(simdi: _simdi),
                        ),
                      )
                    : Text(
                        DateFormat('HH:mm').format(_simdi),
                        style: TextStyle(
                          fontSize: _kadranModeli == 3 ? 42 : 35,
                          fontWeight: FontWeight.w800,
                          letterSpacing: _kadranModeli == 2 ? 1.5 : 0.4,
                          color: _kadranModeli == 3
                              ? const Color(0xFFFDE68A)
                              : (_kadranModeli == 2
                                  ? const Color(0xFF7DD3FC)
                                  : Colors.white),
                          height: 1.05,
                        ),
                      ),
              ),
              const SizedBox(height: 5),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    colors: _kadranModeli == 2
                        ? [const Color(0xFF0C2A42), const Color(0xFF071B2C)]
                        : [const Color(0xFF144034), const Color(0xFF0B271F)],
                  ),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                  ),
                ),
                child: Text(
                  '$hedefAd • $h:$m:$sec',
                  style: const TextStyle(
                    color: Color(0xFFFDE68A),
                    fontSize: 11.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ),
              const SizedBox(height: 7),
              Wrap(
                alignment: WrapAlignment.center,
                spacing: 5,
                runSpacing: 5,
                children: [
                  _miniMenuButon(Icons.schedule_rounded, 'Vakit', 1),
                  _miniMenuButon(Icons.touch_app_rounded, 'Zikir', 2),
                  _miniMenuButon(Icons.explore_rounded, 'Kıble', 3),
                  _miniMenuButon(Icons.menu_book_rounded, 'Dua', 4),
                  GestureDetector(
                    onTap: () async {
                      HapticFeedback.selectionClick();
                      final yeni = (_kadranModeli + 1) % _kadranAdlari.length;
                      setState(() => _kadranModeli = yeni);
                      final prefs = await SharedPreferences.getInstance();
                      await prefs.setInt('wear_kadran_modeli', yeni);
                    },
                    child: Container(
                      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 5),
                      decoration: BoxDecoration(
                        color: const Color(0xFFE5C158).withValues(alpha: 0.16),
                        borderRadius: BorderRadius.circular(12),
                        border: Border.all(
                          color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                        ),
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          const Icon(Icons.watch_rounded, size: 12, color: Color(0xFFE5C158)),
                          const SizedBox(width: 3),
                          Text(
                            _kadranAdlari[_kadranModeli].split(' ').first,
                            style: const TextStyle(
                              color: Color(0xFFFDE68A),
                              fontSize: 10,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sehirSecSayfasi() {
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 26),
      itemCount: _sehirler.length + 1,
      itemBuilder: (context, idx) {
        if (idx == 0) {
          return _ustGeriButonu('Şehir Seç (${_sehirler.length})');
        }
        final i = idx - 1;
        final sehir = _sehirler[i];
        final secili = i == _sehirIdx;
        return GestureDetector(
          onTap: () {
            HapticFeedback.mediumImpact();
            setState(() {
              _sehirIdx = i;
              _sekme = 0;
            });
            _kaydet();
          },
          child: Container(
            margin: const EdgeInsets.only(bottom: 5),
            padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
            decoration: BoxDecoration(
              color: secili ? const Color(0xFF0E4A3B) : const Color(0xFF0D1D18),
              borderRadius: BorderRadius.circular(14),
              border: secili
                  ? Border.all(color: const Color(0xFFF0C75E), width: 1.2)
                  : null,
            ),
            child: Row(
              children: [
                Expanded(
                  child: Text(
                    sehir.ad,
                    style: TextStyle(
                      fontSize: 12.5,
                      fontWeight: secili ? FontWeight.bold : FontWeight.w500,
                      color: secili ? const Color(0xFFFFE082) : Colors.white,
                    ),
                  ),
                ),
                if (secili)
                  const Icon(
                    Icons.check_circle_rounded,
                    size: 15,
                    color: Color(0xFF5EEAD4),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  Widget _vakitlerSayfasi(_Sehir s, PrayerTimes v) {
    final fmt = DateFormat('HH:mm');
    final satirlar = [
      ('İmsak', fmt.format(v.fajr), 'sabah'),
      ('Güneş', fmt.format(v.sunrise), null),
      ('Öğle', fmt.format(v.dhuhr), 'ogle'),
      ('İkindi', fmt.format(v.asr), 'ikindi'),
      ('Akşam', fmt.format(v.maghrib), 'aksam'),
      ('Yatsı', fmt.format(v.isha), 'yatsi'),
    ];
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 26),
      children: [
        _ustGeriButonu('${s.ad} (${_kilinanlar.length}/5)'),
        ...satirlar.map((e) {
          final key = e.$3;
          final ok = key != null && _kilinanlar.contains(key);
          return GestureDetector(
            onTap: key == null
                ? null
                : () {
                    HapticFeedback.lightImpact();
                    setState(() {
                      if (ok) {
                        _kilinanlar.remove(key);
                      } else {
                        _kilinanlar.add(key);
                      }
                    });
                    _kaydet();
                  },
            child: Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: ok ? const Color(0xFF0E4A3B) : const Color(0xFF0D1D18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(
                    e.$1,
                    style: const TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  const Spacer(),
                  Text(
                    e.$2,
                    style: const TextStyle(
                      fontSize: 12,
                      color: Color(0xFFFFE082),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                  if (key != null) ...[
                    const SizedBox(width: 6),
                    Icon(
                      ok ? Icons.check_circle : Icons.radio_button_unchecked,
                      size: 14,
                      color: ok ? const Color(0xFF5EEAD4) : Colors.white38,
                    ),
                  ],
                ],
              ),
            ),
          );
        }),
      ],
    );
  }

  Widget _zikirSayfasi() {
    final (ad, hedef) = _zikirler[_zikirIdx];
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 16),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            _ustGeriButonu('Tesbih'),
            GestureDetector(
              onTap: () {
                HapticFeedback.selectionClick();
                setState(() {
                  _zikirIdx = (_zikirIdx + 1) % _zikirler.length;
                  _zikirSayac = 0;
                });
                _kaydet();
              },
              child: Text(
                '$ad ($hedef) ▾',
                style: const TextStyle(
                  color: Color(0xFF7CE8C4),
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 6),
            GestureDetector(
              onTap: () {
                setState(() => _zikirSayac++);
                if (_zikirSayac % hedef == 0) {
                  HapticFeedback.heavyImpact();
                } else {
                  HapticFeedback.lightImpact();
                }
                _kaydet();
              },
              onLongPress: () {
                HapticFeedback.mediumImpact();
                setState(() => _zikirSayac = 0);
                _kaydet();
              },
              child: Container(
                width: 96,
                height: 96,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  gradient: const RadialGradient(
                    colors: [Color(0xFF137A62), Color(0xFF073127)],
                  ),
                  border: Border.all(color: const Color(0xFFF0C75E), width: 2.5),
                ),
                child: Text(
                  '$_zikirSayac',
                  style: const TextStyle(
                    fontSize: 32,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 5),
            const Text(
              'Dokun: +1 • Uzun bas: Sıfırla',
              style: TextStyle(color: Colors.white38, fontSize: 9.5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _kibleSayfasi(double kibleAcisi) {
    return StreamBuilder<CompassEvent>(
      stream: FlutterCompass.events,
      builder: (context, snap) {
        final heading = snap.data?.heading;
        if (heading == null) {
          return Center(
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _ustGeriButonu('Kıble'),
                const Icon(Icons.explore, color: Color(0xFFF0C75E), size: 30),
                const SizedBox(height: 6),
                Text(
                  'Kıble: ${kibleAcisi.round()}°',
                  style: const TextStyle(
                    fontSize: 16,
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const Text(
                  'Pusula sensörü bekleniyor',
                  style: TextStyle(fontSize: 10, color: Colors.white54),
                ),
              ],
            ),
          );
        }
        final fark = ((kibleAcisi - heading + 540) % 360) - 180;
        final hizali = fark.abs() <= 6;
        if (hizali && !_oncekiHizali) {
          HapticFeedback.heavyImpact();
        }
        _oncekiHizali = hizali;

        return Center(
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              _ustGeriButonu(hizali ? 'KIBLE HİZALI' : 'Kıble ${fark.abs().round()}°'),
              const SizedBox(height: 4),
              Transform.rotate(
                angle: fark * math.pi / 180,
                child: Icon(
                  Icons.navigation_rounded,
                  size: 58,
                  color: hizali
                      ? const Color(0xFF5EEAD4)
                      : const Color(0xFFF0C75E),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                'Kâbe ${kibleAcisi.round()}°',
                style: const TextStyle(color: Colors.white60, fontSize: 10.5),
              ),
            ],
          ),
        );
      },
    );
  }

  Widget _dualarSayfasi() {
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 18, 16, 26),
      children: [
        _ustGeriButonu('Dualar & 32 Farz'),
        ..._kisaDualar.map(
          (d) => Container(
            margin: const EdgeInsets.only(bottom: 6),
            padding: const EdgeInsets.all(9),
            decoration: BoxDecoration(
              color: const Color(0xFF0D1D18),
              borderRadius: BorderRadius.circular(12),
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  d.$1,
                  style: const TextStyle(
                    color: Color(0xFF7CE8C4),
                    fontWeight: FontWeight.bold,
                    fontSize: 11.5,
                  ),
                ),
                const SizedBox(height: 3),
                Text(
                  d.$2,
                  style: const TextStyle(fontSize: 10.5, height: 1.35),
                ),
              ],
            ),
          ),
        ),
      ],
    );
  }
}

class _HalkaPainter extends CustomPainter {
  final double oran;
  _HalkaPainter({required this.oran});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = math.min(size.width, size.height) / 2 - 5;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * oran.clamp(0.03, 1.0),
      false,
      Paint()
        ..color = const Color(0xFFF0C75E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 4.5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HalkaPainter old) => old.oran != oran;
}


class _AnalogSaatPainter extends CustomPainter {
  final DateTime simdi;
  const _AnalogSaatPainter({required this.simdi});

  @override
  void paint(Canvas canvas, Size size) {
    final c = Offset(size.width / 2, size.height / 2);
    final r = size.width / 2 - 2;

    // Zümrüt kadran zemini & altın çerçeve
    final bg = Paint()
      ..shader = const RadialGradient(
        colors: [Color(0xFF10382D), Color(0xFF051410)],
      ).createShader(Rect.fromCircle(center: c, radius: r));
    canvas.drawCircle(c, r, bg);

    final ring = Paint()
      ..color = const Color(0xFFE5C158)
      ..style = PaintingStyle.stroke
      ..strokeWidth = 2.0;
    canvas.drawCircle(c, r, ring);

    // 12 saat çizgisi
    final tickPaint = Paint()
      ..color = const Color(0xFFE5C158).withValues(alpha: 0.78)
      ..strokeCap = StrokeCap.round;
    for (int i = 0; i < 12; i++) {
      final a = (i * 30 - 90) * math.pi / 180;
      final ana = i % 3 == 0;
      tickPaint.strokeWidth = ana ? 2.0 : 1.0;
      final p1 = Offset(c.dx + math.cos(a) * (r - (ana ? 8 : 5)), c.dy + math.sin(a) * (r - (ana ? 8 : 5)));
      final p2 = Offset(c.dx + math.cos(a) * (r - 2.5), c.dy + math.sin(a) * (r - 2.5));
      canvas.drawLine(p1, p2, tickPaint);
    }

    // Akrep (saat)
    final saatAci = (((simdi.hour % 12) + simdi.minute / 60.0) * 30 - 90) * math.pi / 180;
    canvas.drawLine(
      c,
      Offset(c.dx + math.cos(saatAci) * (r * 0.48), c.dy + math.sin(saatAci) * (r * 0.48)),
      Paint()
        ..color = Colors.white
        ..strokeWidth = 3.0
        ..strokeCap = StrokeCap.round,
    );

    // Yelkovan (dakika)
    final dkAci = ((simdi.minute + simdi.second / 60.0) * 6 - 90) * math.pi / 180;
    canvas.drawLine(
      c,
      Offset(c.dx + math.cos(dkAci) * (r * 0.68), c.dy + math.sin(dkAci) * (r * 0.68)),
      Paint()
        ..color = const Color(0xFFFDE68A)
        ..strokeWidth = 2.1
        ..strokeCap = StrokeCap.round,
    );

    // Saniye
    final snAci = (simdi.second * 6 - 90) * math.pi / 180;
    canvas.drawLine(
      c,
      Offset(c.dx + math.cos(snAci) * (r * 0.76), c.dy + math.sin(snAci) * (r * 0.76)),
      Paint()
        ..color = const Color(0xFF5EEAD4)
        ..strokeWidth = 1.1
        ..strokeCap = StrokeCap.round,
    );

    canvas.drawCircle(c, 3.2, Paint()..color = const Color(0xFFE5C158));
  }

  @override
  bool shouldRepaint(covariant _AnalogSaatPainter old) =>
      old.simdi.second != simdi.second;
}
