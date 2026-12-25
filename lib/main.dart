import 'dart:async';
import 'dart:math' as math;
import 'package:adhan/adhan.dart';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_compass/flutter_compass.dart';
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
        scaffoldBackgroundColor: const Color(0xFF040D0B),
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
  static const _sehirler = [
    _Sehir('Bandırma', 40.3522, 27.9767),
    _Sehir('İstanbul', 41.0082, 28.9784),
    _Sehir('Ankara', 39.9334, 32.8597),
    _Sehir('İzmir', 38.4237, 27.1428),
    _Sehir('Bursa', 40.1885, 29.0610),
    _Sehir('Balıkesir', 39.6484, 27.8826),
    _Sehir('Konya', 37.8746, 32.4932),
    _Sehir('Antalya', 36.8969, 30.7133),
    _Sehir('Adana', 37.0000, 35.3213),
    _Sehir('Gaziantep', 37.0662, 37.3833),
    _Sehir('Trabzon', 41.0027, 39.7168),
    _Sehir('Diyarbakır', 37.9144, 40.2306),
    _Sehir('Kayseri', 38.7312, 35.4787),
    _Sehir('Eskişehir', 39.7767, 30.5206),
    _Sehir('Samsun', 41.2867, 36.3300),
    _Sehir('Erzurum', 39.9043, 41.2679),
    _Sehir('Kocaeli', 40.7654, 29.9408),
    _Sehir('Mersin', 36.8121, 34.6415),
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
      'Haşr 22-24 Özeti',
      'Hüvallâhüllezî lâ ilâhe illâ hû, âlimül-ğaybi veş-şehâdeti hüver-rahmânür-rahîm...'
    ),
    (
      '32 Farz Özeti',
      'İman (6) • İslam (5) • Namaz (12: 6 dış + 6 iç) • Abdest (4) • Gusül (3) • Teyemmüm (2) = 32 Farz.'
    ),
  ];

  final PageController _pageCtrl = PageController();
  int _sayfa = 0;
  int _sehirIdx = 0;
  int _zikirIdx = 0;
  int _zikirSayac = 0;
  final Set<String> _kilinanlar = {};
  DateTime _simdi = DateTime.now();
  Timer? _timer;
  bool _oncekiHizali = false;

  @override
  void initState() {
    super.initState();
    _yukle();
    _timer = Timer.periodic(const Duration(seconds: 1), (_) {
      if (mounted) setState(() => _simdi = DateTime.now());
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pageCtrl.dispose();
    super.dispose();
  }

  Future<void> _yukle() async {
    final prefs = await SharedPreferences.getInstance();
    final bugun = DateFormat('yyyy-MM-dd').format(DateTime.now());
    if (mounted) {
      setState(() {
        _sehirIdx = (prefs.getInt('wear_sehir_idx') ?? 0)
            .clamp(0, _sehirler.length - 1);
        _zikirSayac = prefs.getInt('wear_zikir') ?? 0;
        _zikirIdx = (prefs.getInt('wear_zikir_idx') ?? 0)
            .clamp(0, _zikirler.length - 1);
        _kilinanlar
          ..clear()
          ..addAll(prefs.getStringList('wear_namaz_$bugun') ?? []);
      });
    }
  }

  Future<void> _kaydet() async {
    final prefs = await SharedPreferences.getInstance();
    final bugun = DateFormat('yyyy-MM-dd').format(DateTime.now());
    await prefs.setInt('wear_sehir_idx', _sehirIdx);
    await prefs.setInt('wear_zikir', _zikirSayac);
    await prefs.setInt('wear_zikir_idx', _zikirIdx);
    await prefs.setStringList('wear_namaz_$bugun', _kilinanlar.toList());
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

    return Scaffold(
      body: Stack(
        alignment: Alignment.bottomCenter,
        children: [
          PageView(
            controller: _pageCtrl,
            onPageChanged: (i) => setState(() => _sayfa = i),
            children: [
              _kadranSayfasi(s, vakitler),
              _vakitlerSayfasi(vakitler),
              _zikirSayfasi(),
              _kibleSayfasi(kible),
              _dualarSayfasi(),
            ],
          ),
          // Alt sayfa noktaları
          Padding(
            padding: const EdgeInsets.only(bottom: 6),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: List.generate(5, (i) {
                final aktif = i == _sayfa;
                return Container(
                  margin: const EdgeInsets.symmetric(horizontal: 2.5),
                  width: aktif ? 10 : 4.5,
                  height: 4.5,
                  decoration: BoxDecoration(
                    color: aktif ? const Color(0xFFF0C75E) : Colors.white24,
                    borderRadius: BorderRadius.circular(4),
                  ),
                );
              }),
            ),
          ),
        ],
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
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              GestureDetector(
                onTap: () {
                  HapticFeedback.selectionClick();
                  setState(() => _sehirIdx = (_sehirIdx + 1) % _sehirler.length);
                  _kaydet();
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E382D),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    '${s.ad} ▾',
                    style: const TextStyle(
                      color: Color(0xFF7CE8C4),
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                DateFormat('HH:mm').format(_simdi),
                style: const TextStyle(
                  fontSize: 38,
                  fontWeight: FontWeight.w800,
                  color: Colors.white,
                ),
              ),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                decoration: BoxDecoration(
                  color: const Color(0xFFF0C75E).withValues(alpha: 0.2),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Text(
                  '$hedefAd • $h:$m:$sec',
                  style: const TextStyle(
                    color: Color(0xFFFFE082),
                    fontSize: 12.5,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
              const SizedBox(height: 6),
              const Text(
                'Huzur Vakti • Aspar',
                style: TextStyle(color: Colors.white38, fontSize: 9.5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _vakitlerSayfasi(PrayerTimes v) {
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
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 24),
      children: [
        Center(
          child: Text(
            'Vakitler (${_kilinanlar.length}/5)',
            style: const TextStyle(
              color: Color(0xFFF0C75E),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 6),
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
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: ok ? const Color(0xFF0E4A3B) : const Color(0xFF0D1D18),
                borderRadius: BorderRadius.circular(12),
              ),
              child: Row(
                children: [
                  Text(
                    e.$1,
                    style: const TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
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
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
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
                  color: Color(0xFFF0C75E),
                  fontSize: 11.5,
                  fontWeight: FontWeight.bold,
                ),
              ),
            ),
            const SizedBox(height: 8),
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
                width: 108,
                height: 108,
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
                    fontSize: 34,
                    fontWeight: FontWeight.w800,
                    color: Colors.white,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 6),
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
                const Icon(Icons.explore, color: Color(0xFFF0C75E), size: 32),
                const SizedBox(height: 6),
                Text(
                  'Kıble: ${kibleAcisi.round()}°',
                  style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold),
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
              Text(
                hizali ? 'KIBLE HİZALI' : '${fark.abs().round()}°',
                style: TextStyle(
                  color: hizali ? const Color(0xFF5EEAD4) : const Color(0xFFF0C75E),
                  fontWeight: FontWeight.bold,
                  fontSize: 12,
                ),
              ),
              const SizedBox(height: 6),
              Transform.rotate(
                angle: fark * math.pi / 180,
                child: Icon(
                  Icons.navigation_rounded,
                  size: 64,
                  color: hizali ? const Color(0xFF5EEAD4) : const Color(0xFFF0C75E),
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
      padding: const EdgeInsets.fromLTRB(18, 22, 18, 26),
      children: [
        const Center(
          child: Text(
            'Dualar & 32 Farz',
            style: TextStyle(
              color: Color(0xFFF0C75E),
              fontWeight: FontWeight.bold,
              fontSize: 12,
            ),
          ),
        ),
        const SizedBox(height: 6),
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
    final r = math.min(size.width, size.height) / 2 - 6;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..color = Colors.white12
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5,
    );
    canvas.drawArc(
      Rect.fromCircle(center: c, radius: r),
      -math.pi / 2,
      2 * math.pi * oran.clamp(0.03, 1.0),
      false,
      Paint()
        ..color = const Color(0xFFF0C75E)
        ..style = PaintingStyle.stroke
        ..strokeWidth = 5
        ..strokeCap = StrokeCap.round,
    );
  }

  @override
  bool shouldRepaint(covariant _HalkaPainter old) => old.oran != oran;
}
