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
  FlutterError.onError = (details) {
    FlutterError.presentError(details);
  };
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
  final String il;
  final double lat;
  final double lng;
  const _Sehir(this.ad, this.lat, this.lng, {this.il = ''});
  String get gosterim => il.isEmpty || il == ad ? ad : '$ad ($il)';
}

class _YakinCami {
  final String ad;
  final double mesafeM;
  final String yon;
  const _YakinCami(this.ad, this.mesafeM, this.yon);
}

class SaatAnaEkrani extends StatefulWidget {
  const SaatAnaEkrani({super.key});

  @override
  State<SaatAnaEkrani> createState() => _SaatAnaEkraniState();
}

class _SaatAnaEkraniState extends State<SaatAnaEkrani> {
  // 81 İl + Bandırma (alfabetik ve Bandırma başa sabit)
  // 81 İl ve Türkiye'nin Tüm 973 İlçesi (Bandırma varsayılan olarak başta)
  static const List<_Sehir> _sehirler = [
    _Sehir('Bandırma', 40.3522, 27.9767, il: 'Balıkesir'),
    _Sehir('Adana', 37.0017, 35.3289, il: 'Adana'),
    _Sehir('Aladağ', 37.5467, 35.395, il: 'Adana'),
    _Sehir('Ceyhan', 37.0286, 35.8147, il: 'Adana'),
    _Sehir('Feke', 37.8182, 35.9109, il: 'Adana'),
    _Sehir('Karaisalı', 37.2585, 35.0553, il: 'Adana'),
    _Sehir('Karataş', 36.5689, 35.3835, il: 'Adana'),
    _Sehir('Kozan', 37.4528, 35.8189, il: 'Adana'),
    _Sehir('Pozantı', 37.4256, 34.8736, il: 'Adana'),
    _Sehir('Saimbeyli', 37.9897, 36.0897, il: 'Adana'),
    _Sehir('Sarıçam', 37.1507, 35.509, il: 'Adana'),
    _Sehir('Seyhan', 36.9676, 35.2601, il: 'Adana'),
    _Sehir('Tufanbeyli', 38.2612, 36.2222, il: 'Adana'),
    _Sehir('Yumurtalık', 36.7727, 35.79, il: 'Adana'),
    _Sehir('Yüreğir', 36.9979, 35.3439, il: 'Adana'),
    _Sehir('Çukurova', 37.04, 35.2721, il: 'Adana'),
    _Sehir('İmamoğlu', 37.2596, 35.6582, il: 'Adana'),
    _Sehir('Adıyaman', 37.7647, 38.2786, il: 'Adıyaman'),
    _Sehir('Besni', 37.6932, 37.8611, il: 'Adıyaman'),
    _Sehir('Gerger', 38.0289, 39.0343, il: 'Adıyaman'),
    _Sehir('Gölbaşı', 37.7839, 37.6381, il: 'Adıyaman'),
    _Sehir('Kahta', 37.7904, 38.6186, il: 'Adıyaman'),
    _Sehir('Samsat', 37.5832, 38.4837, il: 'Adıyaman'),
    _Sehir('Sincik', 38.0292, 38.6348, il: 'Adıyaman'),
    _Sehir('Tut', 37.7966, 37.9151, il: 'Adıyaman'),
    _Sehir('Çelikhan', 38.0325, 38.2363, il: 'Adıyaman'),
    _Sehir('Afyonkarahisar', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Bayat', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Başmakçı', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Bolvadin', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Dazkırı', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Dinar', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Emirdağ', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Evciler', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Hocalar', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Kızılören', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Sandıklı', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Sinanpaşa', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Sultandağı', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Çay', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Çobanlar', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('İhsaniye', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('İscehisar', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Şuhut', 38.7503, 30.5567, il: 'Afyonkarahisar'),
    _Sehir('Aksaray', 38.3667, 34.0333, il: 'Aksaray'),
    _Sehir('Ağaçören', 38.869, 33.9141, il: 'Aksaray'),
    _Sehir('Eskil', 38.4021, 33.4134, il: 'Aksaray'),
    _Sehir('Gülağaç', 38.3942, 34.3459, il: 'Aksaray'),
    _Sehir('Güzelyurt', 38.2775, 34.3726, il: 'Aksaray'),
    _Sehir('Ortaköy', 38.7375, 34.0398, il: 'Aksaray'),
    _Sehir('Sarıyahşi', 38.9858, 33.8448, il: 'Aksaray'),
    _Sehir('Sultanhanı', 38.3667, 34.0333, il: 'Aksaray'),
    _Sehir('Amasya', 40.6497, 35.8353, il: 'Amasya'),
    _Sehir('Göynücek', 40.3974, 35.5242, il: 'Amasya'),
    _Sehir('Gümüşhacıköy', 40.8736, 35.2159, il: 'Amasya'),
    _Sehir('Hamamözü', 40.7827, 35.0233, il: 'Amasya'),
    _Sehir('Merzifon', 40.8748, 35.4618, il: 'Amasya'),
    _Sehir('Suluova', 40.8365, 35.6456, il: 'Amasya'),
    _Sehir('Taşova', 40.7607, 36.3222, il: 'Amasya'),
    _Sehir('Ankara', 39.9208, 32.8541, il: 'Ankara'),
    _Sehir('Akyurt', 40.1311, 33.0827, il: 'Ankara'),
    _Sehir('Altındağ', 39.9533, 32.8612, il: 'Ankara'),
    _Sehir('Ayaş', 40.0196, 32.3325, il: 'Ankara'),
    _Sehir('Bala', 39.5534, 33.1238, il: 'Ankara'),
    _Sehir('Beypazarı', 40.1682, 31.9203, il: 'Ankara'),
    _Sehir('Elmadağ', 39.9223, 33.2263, il: 'Ankara'),
    _Sehir('Etimesgut', 39.9655, 32.6848, il: 'Ankara'),
    _Sehir('Evren', 39.0204, 33.8058, il: 'Ankara'),
    _Sehir('Gölbaşı', 39.7984, 32.8057, il: 'Ankara'),
    _Sehir('Güdül', 40.2106, 32.2456, il: 'Ankara'),
    _Sehir('Haymana', 39.4343, 32.4955, il: 'Ankara'),
    _Sehir('Kahramankazan', 39.9208, 32.8541, il: 'Ankara'),
    _Sehir('Kalecik', 40.1066, 33.4113, il: 'Ankara'),
    _Sehir('Keçiören', 39.9784, 32.8682, il: 'Ankara'),
    _Sehir('Kızılcahamam', 40.4705, 32.6503, il: 'Ankara'),
    _Sehir('Mamak', 39.9321, 32.9119, il: 'Ankara'),
    _Sehir('Nallıhan', 40.1889, 31.3505, il: 'Ankara'),
    _Sehir('Polatlı', 39.5851, 32.1447, il: 'Ankara'),
    _Sehir('Pursaklar', 40.0385, 32.9034, il: 'Ankara'),
    _Sehir('Sincan', 39.9669, 32.5842, il: 'Ankara'),
    _Sehir('Yenimahalle', 39.9622, 32.8103, il: 'Ankara'),
    _Sehir('Çamlıdere', 40.4918, 32.4766, il: 'Ankara'),
    _Sehir('Çankaya', 39.9242, 32.8613, il: 'Ankara'),
    _Sehir('Çubuk', 40.2389, 33.0328, il: 'Ankara'),
    _Sehir('Şereflikoçhisar', 38.9381, 33.5387, il: 'Ankara'),
    _Sehir('Antalya', 36.8841, 30.7056, il: 'Antalya'),
    _Sehir('Akseki', 37.046, 31.7904, il: 'Antalya'),
    _Sehir('Aksu', 36.9476, 30.8502, il: 'Antalya'),
    _Sehir('Alanya', 36.5444, 31.9954, il: 'Antalya'),
    _Sehir('Demre', 36.2442, 29.9879, il: 'Antalya'),
    _Sehir('Döşemealtı', 37.023, 30.6012, il: 'Antalya'),
    _Sehir('Elmalı', 36.7378, 29.9167, il: 'Antalya'),
    _Sehir('Finike', 36.2972, 30.146, il: 'Antalya'),
    _Sehir('Gazipaşa', 36.2686, 32.3143, il: 'Antalya'),
    _Sehir('Gündoğmuş', 36.8149, 31.999, il: 'Antalya'),
    _Sehir('Kaş', 36.1999, 29.6396, il: 'Antalya'),
    _Sehir('Kemer', 36.6028, 30.5598, il: 'Antalya'),
    _Sehir('Kepez', 36.924, 31.6181, il: 'Antalya'),
    _Sehir('Konyaaltı', 36.8653, 30.6417, il: 'Antalya'),
    _Sehir('Korkuteli', 37.0644, 30.1966, il: 'Antalya'),
    _Sehir('Kumluca', 36.3669, 30.2858, il: 'Antalya'),
    _Sehir('Manavgat', 36.7869, 31.4413, il: 'Antalya'),
    _Sehir('Muratpaşa', 36.8519, 30.7596, il: 'Antalya'),
    _Sehir('Serik', 36.9174, 31.1044, il: 'Antalya'),
    _Sehir('İbradı', 37.096, 31.5955, il: 'Antalya'),
    _Sehir('Ardahan', 41.1083, 42.7, il: 'Ardahan'),
    _Sehir('Damal', 41.3396, 42.8395, il: 'Ardahan'),
    _Sehir('Göle', 40.7934, 42.6095, il: 'Ardahan'),
    _Sehir('Hanak', 41.2334, 42.8478, il: 'Ardahan'),
    _Sehir('Posof', 41.5096, 42.7278, il: 'Ardahan'),
    _Sehir('Çıldır', 41.1269, 43.1351, il: 'Ardahan'),
    _Sehir('Artvin', 41.1822, 41.8189, il: 'Artvin'),
    _Sehir('Ardanuç', 41.1234, 42.0655, il: 'Artvin'),
    _Sehir('Arhavi', 41.3531, 41.309, il: 'Artvin'),
    _Sehir('Borçka', 41.3637, 41.6791, il: 'Artvin'),
    _Sehir('Hopa', 41.3946, 41.4198, il: 'Artvin'),
    _Sehir('Kemalpaşa', 41.1822, 41.8189, il: 'Artvin'),
    _Sehir('Murgul', 41.2785, 41.5623, il: 'Artvin'),
    _Sehir('Yusufeli', 40.8207, 41.5436, il: 'Artvin'),
    _Sehir('Şavşat', 41.2528, 42.3547, il: 'Artvin'),
    _Sehir('Aydın', 37.8444, 27.8456, il: 'Aydın'),
    _Sehir('Bozdoğan', 37.6729, 28.3102, il: 'Aydın'),
    _Sehir('Buharkent', 37.9639, 28.743, il: 'Aydın'),
    _Sehir('Didim', 37.3761, 27.2647, il: 'Aydın'),
    _Sehir('Efeler', 37.8429, 27.8282, il: 'Aydın'),
    _Sehir('Germencik', 37.8726, 27.6011, il: 'Aydın'),
    _Sehir('Karacasu', 37.7291, 28.6072, il: 'Aydın'),
    _Sehir('Karpuzlu', 37.5604, 27.8358, il: 'Aydın'),
    _Sehir('Koçarlı', 37.762, 27.7045, il: 'Aydın'),
    _Sehir('Kuyucak', 37.9139, 28.4598, il: 'Aydın'),
    _Sehir('Kuşadası', 37.8579, 27.261, il: 'Aydın'),
    _Sehir('Köşk', 37.8537, 28.0521, il: 'Aydın'),
    _Sehir('Nazilli', 37.9098, 28.3243, il: 'Aydın'),
    _Sehir('Sultanhisar', 37.8897, 28.1545, il: 'Aydın'),
    _Sehir('Söke', 37.752, 27.4057, il: 'Aydın'),
    _Sehir('Yenipazar', 37.8234, 28.1957, il: 'Aydın'),
    _Sehir('Çine', 37.6141, 28.0611, il: 'Aydın'),
    _Sehir('İncirliova', 37.8538, 27.7234, il: 'Aydın'),
    _Sehir('Ağrı', 39.7194, 43.0506, il: 'Ağrı'),
    _Sehir('Diyadin', 39.5401, 43.6773, il: 'Ağrı'),
    _Sehir('Doğubayazıt', 39.5471, 44.0688, il: 'Ağrı'),
    _Sehir('Eleşkirt', 39.8009, 42.6775, il: 'Ağrı'),
    _Sehir('Hamur', 39.6088, 42.9864, il: 'Ağrı'),
    _Sehir('Patnos', 39.2336, 42.8633, il: 'Ağrı'),
    _Sehir('Taşlıçay', 39.6361, 43.381, il: 'Ağrı'),
    _Sehir('Tutak', 39.5422, 42.7718, il: 'Ağrı'),
    _Sehir('Balıkesir', 39.6486, 27.8825, il: 'Balıkesir'),
    _Sehir('Altıeylül', 39.6439, 27.8817, il: 'Balıkesir'),
    _Sehir('Ayvalık', 39.3192, 26.6924, il: 'Balıkesir'),
    _Sehir('Balya', 39.7499, 27.5788, il: 'Balıkesir'),
    _Sehir('Bigadiç', 39.3939, 28.1315, il: 'Balıkesir'),
    _Sehir('Burhaniye', 39.5031, 26.9802, il: 'Balıkesir'),
    _Sehir('Dursunbey', 39.5857, 28.6271, il: 'Balıkesir'),
    _Sehir('Edremit', 39.6063, 27.0224, il: 'Balıkesir'),
    _Sehir('Erdek', 40.3983, 27.7917, il: 'Balıkesir'),
    _Sehir('Gömeç', 39.3909, 26.84, il: 'Balıkesir'),
    _Sehir('Gönen', 40.1081, 27.6555, il: 'Balıkesir'),
    _Sehir('Havran', 39.5597, 27.1048, il: 'Balıkesir'),
    _Sehir('Karesi', 39.65, 27.8799, il: 'Balıkesir'),
    _Sehir('Kepsut', 39.6904, 28.1524, il: 'Balıkesir'),
    _Sehir('Manyas', 40.0474, 27.9695, il: 'Balıkesir'),
    _Sehir('Marmara', 40.5873, 27.5569, il: 'Balıkesir'),
    _Sehir('Savaştepe', 39.3834, 27.6539, il: 'Balıkesir'),
    _Sehir('Susurluk', 39.9139, 28.1569, il: 'Balıkesir'),
    _Sehir('Sındırgı', 39.2388, 28.175, il: 'Balıkesir'),
    _Sehir('İvrindi', 39.582, 27.4854, il: 'Balıkesir'),
    _Sehir('Bartın', 41.6333, 32.3333, il: 'Bartın'),
    _Sehir('Amasra', 41.747, 32.3855, il: 'Bartın'),
    _Sehir('Kurucaşile', 41.8439, 32.7207, il: 'Bartın'),
    _Sehir('Ulus', 41.5837, 32.6398, il: 'Bartın'),
    _Sehir('Batman', 37.8833, 41.1333, il: 'Batman'),
    _Sehir('Beşiri', 37.9162, 41.2927, il: 'Batman'),
    _Sehir('Gercüş', 37.5683, 41.3853, il: 'Batman'),
    _Sehir('Hasankeyf', 37.7128, 41.4152, il: 'Batman'),
    _Sehir('Kozluk', 38.1938, 41.4889, il: 'Batman'),
    _Sehir('Sason', 38.334, 41.4201, il: 'Batman'),
    _Sehir('Bayburt', 40.25, 40.2167, il: 'Bayburt'),
    _Sehir('Aydıntepe', 40.3898, 40.1468, il: 'Bayburt'),
    _Sehir('Demirözü', 40.1625, 39.8928, il: 'Bayburt'),
    _Sehir('Bilecik', 40.1456, 29.9792, il: 'Bilecik'),
    _Sehir('Bozüyük', 39.9061, 30.0398, il: 'Bilecik'),
    _Sehir('Gölpazarı', 40.2836, 30.3153, il: 'Bilecik'),
    _Sehir('Osmaneli', 40.3584, 30.0134, il: 'Bilecik'),
    _Sehir('Pazaryeri', 39.9963, 29.9034, il: 'Bilecik'),
    _Sehir('Söğüt', 40.0151, 30.1834, il: 'Bilecik'),
    _Sehir('Yenipazar', 40.178, 30.519, il: 'Bilecik'),
    _Sehir('İnhisar', 40.0491, 30.3856, il: 'Bilecik'),
    _Sehir('Bingöl', 38.885, 40.4986, il: 'Bingöl'),
    _Sehir('Adaklı', 39.2286, 40.4827, il: 'Bingöl'),
    _Sehir('Genç', 38.7484, 40.5539, il: 'Bingöl'),
    _Sehir('Karlıova', 39.298, 41.0144, il: 'Bingöl'),
    _Sehir('Kiğı', 39.3101, 40.349, il: 'Bingöl'),
    _Sehir('Solhan', 38.9679, 41.0538, il: 'Bingöl'),
    _Sehir('Yayladere', 39.228, 40.0691, il: 'Bingöl'),
    _Sehir('Yedisu', 39.4339, 40.5453, il: 'Bingöl'),
    _Sehir('Bitlis', 38.3953, 42.1236, il: 'Bitlis'),
    _Sehir('Adilcevaz', 38.8049, 42.7365, il: 'Bitlis'),
    _Sehir('Ahlat', 38.7553, 42.4871, il: 'Bitlis'),
    _Sehir('Güroymak', 38.5764, 42.0206, il: 'Bitlis'),
    _Sehir('Hizan', 38.2255, 42.4279, il: 'Bitlis'),
    _Sehir('Mutki', 38.4086, 41.9223, il: 'Bitlis'),
    _Sehir('Tatvan', 38.502, 42.2813, il: 'Bitlis'),
    _Sehir('Bolu', 40.7353, 31.6064, il: 'Bolu'),
    _Sehir('Dörtdivan', 40.7208, 32.0625, il: 'Bolu'),
    _Sehir('Gerede', 40.8003, 32.1933, il: 'Bolu'),
    _Sehir('Göynük', 40.4032, 30.7857, il: 'Bolu'),
    _Sehir('Kıbrıscık', 40.408, 31.8522, il: 'Bolu'),
    _Sehir('Mengen', 40.9391, 32.0739, il: 'Bolu'),
    _Sehir('Mudurnu', 40.4626, 31.2119, il: 'Bolu'),
    _Sehir('Seben', 40.4112, 31.5699, il: 'Bolu'),
    _Sehir('Yeniçağa', 40.7713, 32.0303, il: 'Bolu'),
    _Sehir('Burdur', 37.7211, 30.2906, il: 'Burdur'),
    _Sehir('Altınyayla', 36.9976, 29.5446, il: 'Burdur'),
    _Sehir('Ağlasun', 37.6494, 30.534, il: 'Burdur'),
    _Sehir('Bucak', 37.4565, 30.5898, il: 'Burdur'),
    _Sehir('Gölhisar', 37.1408, 29.5075, il: 'Burdur'),
    _Sehir('Karamanlı', 37.3729, 29.8239, il: 'Burdur'),
    _Sehir('Kemer', 37.3533, 30.0612, il: 'Burdur'),
    _Sehir('Tefenni', 37.3095, 29.7747, il: 'Burdur'),
    _Sehir('Yeşilova', 37.5069, 29.7529, il: 'Burdur'),
    _Sehir('Çavdır', 37.1551, 29.6898, il: 'Burdur'),
    _Sehir('Çeltikçi', 37.5338, 30.4827, il: 'Burdur'),
    _Sehir('Bursa', 40.1822, 29.0611, il: 'Bursa'),
    _Sehir('Büyükorhan', 39.7729, 28.8845, il: 'Bursa'),
    _Sehir('Gemlik', 40.4318, 29.1554, il: 'Bursa'),
    _Sehir('Gürsu', 40.2179, 29.1937, il: 'Bursa'),
    _Sehir('Harmancık', 39.6778, 29.1563, il: 'Bursa'),
    _Sehir('Karacabey', 40.216, 28.359, il: 'Bursa'),
    _Sehir('Keles', 39.9129, 29.2359, il: 'Bursa'),
    _Sehir('Kestel', 40.2009, 29.2131, il: 'Bursa'),
    _Sehir('Mudanya', 40.377, 28.8832, il: 'Bursa'),
    _Sehir('Mustafakemalpaşa', 40.0394, 28.4052, il: 'Bursa'),
    _Sehir('Nilüfer', 40.2861, 28.9412, il: 'Bursa'),
    _Sehir('Orhaneli', 39.9038, 28.9907, il: 'Bursa'),
    _Sehir('Orhangazi', 40.4901, 29.3088, il: 'Bursa'),
    _Sehir('Osmangazi', 40.1965, 29.0559, il: 'Bursa'),
    _Sehir('Yenişehir', 40.2642, 29.6507, il: 'Bursa'),
    _Sehir('Yıldırım', 40.1895, 29.0857, il: 'Bursa'),
    _Sehir('İnegöl', 40.0801, 29.5097, il: 'Bursa'),
    _Sehir('İznik', 40.4295, 29.7197, il: 'Bursa'),
    _Sehir('Denizli', 37.7764, 29.0861, il: 'Denizli'),
    _Sehir('Acıpayam', 37.4279, 29.351, il: 'Denizli'),
    _Sehir('Babadağ', 37.8102, 28.8589, il: 'Denizli'),
    _Sehir('Baklan', 37.9767, 29.6069, il: 'Denizli'),
    _Sehir('Bekilli', 38.2302, 29.4188, il: 'Denizli'),
    _Sehir('Beyağaç', 37.236, 28.8975, il: 'Denizli'),
    _Sehir('Bozkurt', 37.821, 29.6064, il: 'Denizli'),
    _Sehir('Buldan', 38.0442, 28.8346, il: 'Denizli'),
    _Sehir('Güney', 38.1555, 29.0647, il: 'Denizli'),
    _Sehir('Honaz', 37.757, 29.2643, il: 'Denizli'),
    _Sehir('Kale', 37.4521, 28.8511, il: 'Denizli'),
    _Sehir('Merkezefendi', 37.7737, 29.0605, il: 'Denizli'),
    _Sehir('Pamukkale', 37.9186, 29.1103, il: 'Denizli'),
    _Sehir('Sarayköy', 37.9245, 28.9231, il: 'Denizli'),
    _Sehir('Serinhisar', 37.588, 29.266, il: 'Denizli'),
    _Sehir('Tavas', 37.5731, 29.0713, il: 'Denizli'),
    _Sehir('Çal', 38.083, 29.3983, il: 'Denizli'),
    _Sehir('Çameli', 37.0768, 29.3515, il: 'Denizli'),
    _Sehir('Çardak', 37.8252, 29.6696, il: 'Denizli'),
    _Sehir('Çivril', 38.3021, 29.7403, il: 'Denizli'),
    _Sehir('Diyarbakır', 37.9142, 40.2306, il: 'Diyarbakır'),
    _Sehir('Bağlar', 37.925, 40.211, il: 'Diyarbakır'),
    _Sehir('Bismil', 37.85, 40.6691, il: 'Diyarbakır'),
    _Sehir('Dicle', 38.3733, 40.0756, il: 'Diyarbakır'),
    _Sehir('Ergani', 38.268, 39.7617, il: 'Diyarbakır'),
    _Sehir('Eğil', 38.2579, 40.0812, il: 'Diyarbakır'),
    _Sehir('Hani', 38.4112, 40.3962, il: 'Diyarbakır'),
    _Sehir('Hazro', 38.15, 40.498, il: 'Diyarbakır'),
    _Sehir('Kayapınar', 37.9323, 40.1806, il: 'Diyarbakır'),
    _Sehir('Kocaköy', 38.2917, 40.5052, il: 'Diyarbakır'),
    _Sehir('Kulp', 38.5007, 41.0107, il: 'Diyarbakır'),
    _Sehir('Lice', 38.4536, 40.6518, il: 'Diyarbakır'),
    _Sehir('Silvan', 38.142, 41.0109, il: 'Diyarbakır'),
    _Sehir('Sur', 37.9145, 40.2317, il: 'Diyarbakır'),
    _Sehir('Yenişehir', 37.925, 40.211, il: 'Diyarbakır'),
    _Sehir('Çermik', 38.1355, 39.4561, il: 'Diyarbakır'),
    _Sehir('Çüngüş', 38.2128, 39.2891, il: 'Diyarbakır'),
    _Sehir('Çınar', 37.7241, 40.4135, il: 'Diyarbakır'),
    _Sehir('Düzce', 40.8333, 31.1667, il: 'Düzce'),
    _Sehir('Akçakoca', 41.0882, 31.124, il: 'Düzce'),
    _Sehir('Cumayeri', 40.8733, 30.9508, il: 'Düzce'),
    _Sehir('Gölyaka', 40.7767, 30.9964, il: 'Düzce'),
    _Sehir('Gümüşova', 40.846, 30.9391, il: 'Düzce'),
    _Sehir('Kaynaşlı', 40.776, 31.3039, il: 'Düzce'),
    _Sehir('Yığılca', 40.9603, 31.4433, il: 'Düzce'),
    _Sehir('Çilimli', 40.8934, 31.0466, il: 'Düzce'),
    _Sehir('Edirne', 41.6708, 26.5556, il: 'Edirne'),
    _Sehir('Enez', 40.725, 26.0846, il: 'Edirne'),
    _Sehir('Havsa', 41.5492, 26.822, il: 'Edirne'),
    _Sehir('Keşan', 40.8573, 26.6297, il: 'Edirne'),
    _Sehir('Lalapaşa', 41.8391, 26.7346, il: 'Edirne'),
    _Sehir('Meriç', 41.1903, 26.4193, il: 'Edirne'),
    _Sehir('Süloğlu', 41.7675, 26.9117, il: 'Edirne'),
    _Sehir('Uzunköprü', 41.267, 26.6877, il: 'Edirne'),
    _Sehir('İpsala', 40.9215, 26.3843, il: 'Edirne'),
    _Sehir('Elazığ', 38.6806, 39.2264, il: 'Elazığ'),
    _Sehir('Alacakaya', 38.4667, 39.862, il: 'Elazığ'),
    _Sehir('Arıcak', 38.5635, 40.1346, il: 'Elazığ'),
    _Sehir('Ağın', 38.943, 38.7156, il: 'Elazığ'),
    _Sehir('Baskil', 38.5678, 38.8237, il: 'Elazığ'),
    _Sehir('Karakoçan', 38.9558, 40.0359, il: 'Elazığ'),
    _Sehir('Keban', 38.7939, 38.7445, il: 'Elazığ'),
    _Sehir('Kovancılar', 38.7179, 39.8666, il: 'Elazığ'),
    _Sehir('Maden', 38.3917, 39.6676, il: 'Elazığ'),
    _Sehir('Palu', 38.6924, 39.9325, il: 'Elazığ'),
    _Sehir('Sivrice', 38.447, 39.3093, il: 'Elazığ'),
    _Sehir('Erzincan', 39.75, 39.5, il: 'Erzincan'),
    _Sehir('Kemah', 39.6023, 39.035, il: 'Erzincan'),
    _Sehir('Kemaliye', 39.262, 38.4969, il: 'Erzincan'),
    _Sehir('Otlukbeli', 39.9736, 40.0221, il: 'Erzincan'),
    _Sehir('Refahiye', 39.8996, 38.7681, il: 'Erzincan'),
    _Sehir('Tercan', 39.7776, 40.3837, il: 'Erzincan'),
    _Sehir('Çayırlı', 39.8055, 40.0371, il: 'Erzincan'),
    _Sehir('Üzümlü', 39.7103, 39.7013, il: 'Erzincan'),
    _Sehir('İliç', 39.4565, 38.5647, il: 'Erzincan'),
    _Sehir('Erzurum', 39.9086, 41.2769, il: 'Erzurum'),
    _Sehir('Aziziye', 39.9458, 41.1052, il: 'Erzurum'),
    _Sehir('Aşkale', 39.9202, 40.6947, il: 'Erzurum'),
    _Sehir('Horasan', 40.04, 42.1689, il: 'Erzurum'),
    _Sehir('Hınıs', 39.3593, 41.7106, il: 'Erzurum'),
    _Sehir('Karayazı', 39.7028, 42.1456, il: 'Erzurum'),
    _Sehir('Karaçoban', 39.3507, 42.1127, il: 'Erzurum'),
    _Sehir('Köprüköy', 39.9736, 41.8731, il: 'Erzurum'),
    _Sehir('Narman', 40.3437, 41.8702, il: 'Erzurum'),
    _Sehir('Oltu', 40.546, 41.9956, il: 'Erzurum'),
    _Sehir('Olur', 40.8278, 42.1286, il: 'Erzurum'),
    _Sehir('Palandöken', 39.8873, 41.2645, il: 'Erzurum'),
    _Sehir('Pasinler', 39.9086, 41.2769, il: 'Erzurum'),
    _Sehir('Pazaryolu', 40.4145, 40.7738, il: 'Erzurum'),
    _Sehir('Tekman', 39.6457, 41.5074, il: 'Erzurum'),
    _Sehir('Tortum', 40.2957, 41.55, il: 'Erzurum'),
    _Sehir('Uzundere', 40.5316, 41.5478, il: 'Erzurum'),
    _Sehir('Yakutiye', 39.9055, 41.2735, il: 'Erzurum'),
    _Sehir('Çat', 39.612, 40.9776, il: 'Erzurum'),
    _Sehir('İspir', 40.4843, 41.0005, il: 'Erzurum'),
    _Sehir('Şenkaya', 40.5614, 42.3451, il: 'Erzurum'),
    _Sehir('Eskişehir', 39.7764, 30.5206, il: 'Eskişehir'),
    _Sehir('Alpu', 39.7658, 30.9586, il: 'Eskişehir'),
    _Sehir('Beylikova', 39.6894, 31.2058, il: 'Eskişehir'),
    _Sehir('Günyüzü', 39.3842, 31.81, il: 'Eskişehir'),
    _Sehir('Han', 39.1606, 30.8617, il: 'Eskişehir'),
    _Sehir('Mahmudiye', 39.4944, 30.9864, il: 'Eskişehir'),
    _Sehir('Mihalgazi', 40.0261, 30.5768, il: 'Eskişehir'),
    _Sehir('Mihalıççık', 39.866, 31.4956, il: 'Eskişehir'),
    _Sehir('Odunpazarı', 39.7668, 30.541, il: 'Eskişehir'),
    _Sehir('Sarıcakaya', 40.0374, 30.6176, il: 'Eskişehir'),
    _Sehir('Seyitgazi', 39.4456, 30.6939, il: 'Eskişehir'),
    _Sehir('Sivrihisar', 39.4513, 31.5378, il: 'Eskişehir'),
    _Sehir('Tepebaşı', 39.784, 30.5012, il: 'Eskişehir'),
    _Sehir('Çifteler', 39.382, 31.0408, il: 'Eskişehir'),
    _Sehir('İnönü', 39.8225, 30.1455, il: 'Eskişehir'),
    _Sehir('Gaziantep', 37.0667, 37.3833, il: 'Gaziantep'),
    _Sehir('Araban', 37.4254, 37.6896, il: 'Gaziantep'),
    _Sehir('Karkamış', 36.8358, 37.9953, il: 'Gaziantep'),
    _Sehir('Nizip', 37.0099, 37.7969, il: 'Gaziantep'),
    _Sehir('Nurdağı', 37.176, 36.7406, il: 'Gaziantep'),
    _Sehir('Oğuzeli', 36.9653, 37.5107, il: 'Gaziantep'),
    _Sehir('Yavuzeli', 37.3183, 37.5668, il: 'Gaziantep'),
    _Sehir('İslahiye', 37.0253, 36.6311, il: 'Gaziantep'),
    _Sehir('Şahinbey', 36.907, 37.2025, il: 'Gaziantep'),
    _Sehir('Şehitkamil', 37.0719, 37.379, il: 'Gaziantep'),
    _Sehir('Giresun', 40.9167, 38.4, il: 'Giresun'),
    _Sehir('Alucra', 40.3182, 38.7675, il: 'Giresun'),
    _Sehir('Bulancak', 40.9375, 38.232, il: 'Giresun'),
    _Sehir('Dereli', 40.7399, 38.4494, il: 'Giresun'),
    _Sehir('Doğankent', 40.8102, 38.9162, il: 'Giresun'),
    _Sehir('Espiye', 40.9497, 38.7085, il: 'Giresun'),
    _Sehir('Eynesil', 41.063, 39.141, il: 'Giresun'),
    _Sehir('Görele', 41.0323, 39.0027, il: 'Giresun'),
    _Sehir('Güce', 40.893, 38.8076, il: 'Giresun'),
    _Sehir('Keşap', 40.9156, 38.513, il: 'Giresun'),
    _Sehir('Piraziz', 40.9546, 38.1196, il: 'Giresun'),
    _Sehir('Tirebolu', 41.0075, 38.8146, il: 'Giresun'),
    _Sehir('Yağlıdere', 40.8642, 38.6224, il: 'Giresun'),
    _Sehir('Çamoluk', 40.1299, 38.7496, il: 'Giresun'),
    _Sehir('Çanakçı', 40.888, 39.0097, il: 'Giresun'),
    _Sehir('Şebinkarahisar', 40.2879, 38.4186, il: 'Giresun'),
    _Sehir('Gümüşhane', 40.45, 39.4833, il: 'Gümüşhane'),
    _Sehir('Kelkit', 40.1287, 39.4323, il: 'Gümüşhane'),
    _Sehir('Köse', 40.2104, 39.6531, il: 'Gümüşhane'),
    _Sehir('Kürtün', 40.7003, 39.0876, il: 'Gümüşhane'),
    _Sehir('Torul', 40.5582, 39.192, il: 'Gümüşhane'),
    _Sehir('Şiran', 40.1908, 39.1268, il: 'Gümüşhane'),
    _Sehir('Hakkari', 37.5833, 43.7333, il: 'Hakkari'),
    _Sehir('Derecik', 37.5833, 43.7333, il: 'Hakkari'),
    _Sehir('Yüksekova', 37.5717, 44.2823, il: 'Hakkari'),
    _Sehir('Çukurca', 37.2469, 43.6123, il: 'Hakkari'),
    _Sehir('Şemdinli', 37.3034, 44.577, il: 'Hakkari'),
    _Sehir('Hatay', 36.2, 36.1667, il: 'Hatay'),
    _Sehir('Altınözü', 36.1167, 36.25, il: 'Hatay'),
    _Sehir('Antakya', 36.1968, 36.1612, il: 'Hatay'),
    _Sehir('Arsuz', 36.416, 35.8818, il: 'Hatay'),
    _Sehir('Belen', 36.4906, 36.1945, il: 'Hatay'),
    _Sehir('Defne', 36.194, 36.1463, il: 'Hatay'),
    _Sehir('Dörtyol', 36.8434, 36.2216, il: 'Hatay'),
    _Sehir('Erzin', 36.9538, 36.2052, il: 'Hatay'),
    _Sehir('Hassa', 36.7986, 36.522, il: 'Hatay'),
    _Sehir('Kumlu', 36.3627, 36.4511, il: 'Hatay'),
    _Sehir('Kırıkhan', 36.4967, 36.3607, il: 'Hatay'),
    _Sehir('Payas', 36.7783, 36.216, il: 'Hatay'),
    _Sehir('Reyhanlı', 36.2685, 36.5676, il: 'Hatay'),
    _Sehir('Samandağ', 36.087, 35.9685, il: 'Hatay'),
    _Sehir('Yayladağı', 35.903, 36.0627, il: 'Hatay'),
    _Sehir('İskenderun', 36.5847, 36.1756, il: 'Hatay'),
    _Sehir('Isparta', 37.7667, 30.55, il: 'Isparta'),
    _Sehir('Aksu', 37.7993, 31.0696, il: 'Isparta'),
    _Sehir('Atabey', 37.9506, 30.6408, il: 'Isparta'),
    _Sehir('Eğirdir', 37.8741, 30.8509, il: 'Isparta'),
    _Sehir('Gelendost', 38.1208, 31.0148, il: 'Isparta'),
    _Sehir('Gönen', 37.9589, 30.5123, il: 'Isparta'),
    _Sehir('Keçiborlu', 37.9431, 30.3014, il: 'Isparta'),
    _Sehir('Senirkent', 38.1079, 30.5502, il: 'Isparta'),
    _Sehir('Sütçüler', 37.4953, 30.9787, il: 'Isparta'),
    _Sehir('Uluborlu', 38.0783, 30.4509, il: 'Isparta'),
    _Sehir('Yalvaç', 38.2995, 31.1758, il: 'Isparta'),
    _Sehir('Yenişarbademli', 37.7059, 31.3833, il: 'Isparta'),
    _Sehir('Şarkikaraağaç', 38.0798, 31.3618, il: 'Isparta'),
    _Sehir('Iğdır', 39.9167, 44.0333, il: 'Iğdır'),
    _Sehir('Aralık', 39.8739, 44.5161, il: 'Iğdır'),
    _Sehir('Karakoyunlu', 39.9707, 44.1744, il: 'Iğdır'),
    _Sehir('Tuzluca', 40.04, 43.6632, il: 'Iğdır'),
    _Sehir('Kahramanmaraş', 37.5833, 36.9333, il: 'Kahramanmaraş'),
    _Sehir('Afşin', 38.2436, 36.9146, il: 'Kahramanmaraş'),
    _Sehir('Andırın', 37.5757, 36.3498, il: 'Kahramanmaraş'),
    _Sehir('Dulkadiroğlu', 37.5786, 36.9494, il: 'Kahramanmaraş'),
    _Sehir('Ekinözü', 38.0593, 37.1887, il: 'Kahramanmaraş'),
    _Sehir('Elbistan', 38.2065, 37.1931, il: 'Kahramanmaraş'),
    _Sehir('Göksun', 38.0204, 36.4949, il: 'Kahramanmaraş'),
    _Sehir('Nurhak', 37.9656, 37.4474, il: 'Kahramanmaraş'),
    _Sehir('Onikişubat', 37.6003, 36.8397, il: 'Kahramanmaraş'),
    _Sehir('Pazarcık', 37.4895, 37.2936, il: 'Kahramanmaraş'),
    _Sehir('Türkoğlu', 37.3848, 36.8462, il: 'Kahramanmaraş'),
    _Sehir('Çağlayancerit', 37.7502, 37.2932, il: 'Kahramanmaraş'),
    _Sehir('Karabük', 41.2, 32.6333, il: 'Karabük'),
    _Sehir('Eflani', 41.4231, 32.9587, il: 'Karabük'),
    _Sehir('Eskipazar', 40.9445, 32.5322, il: 'Karabük'),
    _Sehir('Ovacık', 41.0733, 32.9175, il: 'Karabük'),
    _Sehir('Safranbolu', 41.2493, 32.6831, il: 'Karabük'),
    _Sehir('Yenice', 41.2002, 32.3292, il: 'Karabük'),
    _Sehir('Karaman', 37.1833, 33.2167, il: 'Karaman'),
    _Sehir('Ayrancı', 37.3618, 33.6893, il: 'Karaman'),
    _Sehir('Başyayla', 36.7537, 32.677, il: 'Karaman'),
    _Sehir('Ermenek', 36.6403, 32.892, il: 'Karaman'),
    _Sehir('Kazımkarabekir', 37.2273, 32.959, il: 'Karaman'),
    _Sehir('Sarıveliler', 36.6986, 32.6178, il: 'Karaman'),
    _Sehir('Kars', 40.6083, 43.0833, il: 'Kars'),
    _Sehir('Akyaka', 40.7426, 43.6274, il: 'Kars'),
    _Sehir('Arpaçay', 40.8467, 43.3321, il: 'Kars'),
    _Sehir('Digor', 40.3751, 43.4142, il: 'Kars'),
    _Sehir('Kağızman', 40.1406, 43.1191, il: 'Kars'),
    _Sehir('Sarıkamış', 40.3334, 42.5905, il: 'Kars'),
    _Sehir('Selim', 40.4641, 42.7906, il: 'Kars'),
    _Sehir('Susuz', 40.7796, 43.1298, il: 'Kars'),
    _Sehir('Kastamonu', 41.3889, 33.7822, il: 'Kastamonu'),
    _Sehir('Abana', 41.9785, 34.0082, il: 'Kastamonu'),
    _Sehir('Araç', 41.2426, 33.3285, il: 'Kastamonu'),
    _Sehir('Azdavay', 41.6425, 33.3057, il: 'Kastamonu'),
    _Sehir('Ağlı', 41.687, 33.5538, il: 'Kastamonu'),
    _Sehir('Bozkurt', 41.9573, 34.0117, il: 'Kastamonu'),
    _Sehir('Cide', 41.8922, 33.0037, il: 'Kastamonu'),
    _Sehir('Daday', 41.4776, 33.4692, il: 'Kastamonu'),
    _Sehir('Devrekani', 41.6039, 33.8352, il: 'Kastamonu'),
    _Sehir('Doğanyurt', 42.0043, 33.4605, il: 'Kastamonu'),
    _Sehir('Hanönü', 41.6249, 34.4654, il: 'Kastamonu'),
    _Sehir('Küre', 41.806, 33.7103, il: 'Kastamonu'),
    _Sehir('Pınarbaşı', 41.6038, 33.1108, il: 'Kastamonu'),
    _Sehir('Seydiler', 41.62, 33.7185, il: 'Kastamonu'),
    _Sehir('Taşköprü', 41.5099, 34.2103, il: 'Kastamonu'),
    _Sehir('Tosya', 41.0175, 34.0395, il: 'Kastamonu'),
    _Sehir('Çatalzeytin', 41.9512, 34.2267, il: 'Kastamonu'),
    _Sehir('İhsangazi', 41.2038, 33.5547, il: 'Kastamonu'),
    _Sehir('İnebolu', 41.9773, 33.7594, il: 'Kastamonu'),
    _Sehir('Şenpazar', 41.8097, 33.2314, il: 'Kastamonu'),
    _Sehir('Kayseri', 38.7311, 35.4789, il: 'Kayseri'),
    _Sehir('Akkışla', 39.0024, 36.1735, il: 'Kayseri'),
    _Sehir('Bünyan', 38.8551, 35.8521, il: 'Kayseri'),
    _Sehir('Develi', 38.3887, 35.4928, il: 'Kayseri'),
    _Sehir('Felahiye', 39.0901, 35.5673, il: 'Kayseri'),
    _Sehir('Hacılar', 38.646, 35.4526, il: 'Kayseri'),
    _Sehir('Kocasinan', 38.7256, 35.4846, il: 'Kayseri'),
    _Sehir('Melikgazi', 38.7209, 35.4993, il: 'Kayseri'),
    _Sehir('Pınarbaşı', 38.7205, 36.395, il: 'Kayseri'),
    _Sehir('Sarıoğlan', 39.0778, 35.967, il: 'Kayseri'),
    _Sehir('Sarız', 38.4806, 36.4978, il: 'Kayseri'),
    _Sehir('Talas', 38.6875, 35.5556, il: 'Kayseri'),
    _Sehir('Tomarza', 38.4479, 35.7991, il: 'Kayseri'),
    _Sehir('Yahyalı', 38.0992, 35.3592, il: 'Kayseri'),
    _Sehir('Yeşilhisar', 38.3568, 35.0848, il: 'Kayseri'),
    _Sehir('Özvatan', 39.1064, 35.699, il: 'Kayseri'),
    _Sehir('İncesu', 38.6233, 35.1839, il: 'Kayseri'),
    _Sehir('Kilis', 36.7167, 37.1167, il: 'Kilis'),
    _Sehir('Elbeyli', 36.675, 37.4669, il: 'Kilis'),
    _Sehir('Musabeyli', 36.8859, 36.9159, il: 'Kilis'),
    _Sehir('Polateli', 36.8424, 37.1437, il: 'Kilis'),
    _Sehir('Kocaeli', 40.7667, 29.9167, il: 'Kocaeli'),
    _Sehir('Başiskele', 40.7381, 30.0001, il: 'Kocaeli'),
    _Sehir('Darıca', 40.7747, 29.4008, il: 'Kocaeli'),
    _Sehir('Derince', 40.7562, 29.8309, il: 'Kocaeli'),
    _Sehir('Dilovası', 40.7851, 29.5413, il: 'Kocaeli'),
    _Sehir('Gebze', 40.8038, 29.4403, il: 'Kocaeli'),
    _Sehir('Gölcük', 40.7177, 29.8193, il: 'Kocaeli'),
    _Sehir('Kandıra', 41.0702, 30.154, il: 'Kocaeli'),
    _Sehir('Karamürsel', 40.692, 29.6167, il: 'Kocaeli'),
    _Sehir('Kartepe', 40.7533, 30.0224, il: 'Kocaeli'),
    _Sehir('Körfez', 40.7757, 29.738, il: 'Kocaeli'),
    _Sehir('Çayırova', 40.8253, 29.37, il: 'Kocaeli'),
    _Sehir('İzmit', 40.775, 29.948, il: 'Kocaeli'),
    _Sehir('Konya', 37.8667, 32.4833, il: 'Konya'),
    _Sehir('Ahırlı', 37.2391, 32.1209, il: 'Konya'),
    _Sehir('Akören', 37.4526, 32.3711, il: 'Konya'),
    _Sehir('Akşehir', 38.3603, 31.418, il: 'Konya'),
    _Sehir('Altınekin', 38.3083, 32.8689, il: 'Konya'),
    _Sehir('Beyşehir', 37.6798, 31.7243, il: 'Konya'),
    _Sehir('Bozkır', 37.1889, 32.2454, il: 'Konya'),
    _Sehir('Cihanbeyli', 38.6569, 32.9233, il: 'Konya'),
    _Sehir('Derbent', 38.012, 32.018, il: 'Konya'),
    _Sehir('Derebucak', 37.3911, 31.5101, il: 'Konya'),
    _Sehir('Doğanhisar', 38.146, 31.6768, il: 'Konya'),
    _Sehir('Emirgazi', 37.9041, 33.8361, il: 'Konya'),
    _Sehir('Ereğli', 37.5123, 34.0488, il: 'Konya'),
    _Sehir('Güneysınır', 37.2679, 32.7274, il: 'Konya'),
    _Sehir('Hadim', 36.9861, 32.4559, il: 'Konya'),
    _Sehir('Halkapınar', 37.4336, 34.1869, il: 'Konya'),
    _Sehir('Hüyük', 37.9513, 31.5993, il: 'Konya'),
    _Sehir('Ilgın', 38.2817, 31.914, il: 'Konya'),
    _Sehir('Kadınhanı', 38.2411, 32.2099, il: 'Konya'),
    _Sehir('Karapınar', 37.7151, 33.5495, il: 'Konya'),
    _Sehir('Karatay', 37.867, 32.5022, il: 'Konya'),
    _Sehir('Kulu', 39.0917, 33.0815, il: 'Konya'),
    _Sehir('Meram', 37.8557, 32.4722, il: 'Konya'),
    _Sehir('Sarayönü', 38.2652, 32.4068, il: 'Konya'),
    _Sehir('Selçuklu', 37.928, 32.5056, il: 'Konya'),
    _Sehir('Seydişehir', 37.4242, 31.8482, il: 'Konya'),
    _Sehir('Taşkent', 36.9246, 32.4946, il: 'Konya'),
    _Sehir('Tuzlukçu', 38.476, 31.6263, il: 'Konya'),
    _Sehir('Yalıhüyük', 37.3005, 32.0855, il: 'Konya'),
    _Sehir('Yunak', 38.8141, 31.7349, il: 'Konya'),
    _Sehir('Çeltik', 39.0228, 31.7931, il: 'Konya'),
    _Sehir('Çumra', 37.5739, 32.781, il: 'Konya'),
    _Sehir('Kütahya', 39.4167, 29.9833, il: 'Kütahya'),
    _Sehir('Altıntaş', 39.058, 30.1086, il: 'Kütahya'),
    _Sehir('Aslanapa', 39.2149, 29.8703, il: 'Kütahya'),
    _Sehir('Domaniç', 39.801, 29.6127, il: 'Kütahya'),
    _Sehir('Dumlupınar', 38.8552, 29.9762, il: 'Kütahya'),
    _Sehir('Emet', 39.3444, 29.2579, il: 'Kütahya'),
    _Sehir('Gediz', 38.9929, 29.4012, il: 'Kütahya'),
    _Sehir('Hisarcık', 39.2465, 29.2359, il: 'Kütahya'),
    _Sehir('Pazarlar', 38.9953, 29.1215, il: 'Kütahya'),
    _Sehir('Simav', 39.0896, 28.9787, il: 'Kütahya'),
    _Sehir('Tavşanlı', 39.547, 29.4914, il: 'Kütahya'),
    _Sehir('Çavdarhisar', 39.1969, 29.6172, il: 'Kütahya'),
    _Sehir('Şaphane', 39.0249, 29.2201, il: 'Kütahya'),
    _Sehir('Kırklareli', 41.7333, 27.2167, il: 'Kırklareli'),
    _Sehir('Babaeski', 41.4313, 27.0918, il: 'Kırklareli'),
    _Sehir('Demirköy', 41.8226, 27.7628, il: 'Kırklareli'),
    _Sehir('Kofçaz', 41.9428, 27.1571, il: 'Kırklareli'),
    _Sehir('Lüleburgaz', 41.4027, 27.3656, il: 'Kırklareli'),
    _Sehir('Pehlivanköy', 41.3471, 26.9244, il: 'Kırklareli'),
    _Sehir('Pınarhisar', 41.6243, 27.5179, il: 'Kırklareli'),
    _Sehir('Vize', 41.573, 27.7671, il: 'Kırklareli'),
    _Sehir('Kırıkkale', 39.85, 33.5167, il: 'Kırıkkale'),
    _Sehir('Bahşılı', 39.8133, 33.4718, il: 'Kırıkkale'),
    _Sehir('Balışeyh', 39.9098, 33.7182, il: 'Kırıkkale'),
    _Sehir('Delice', 39.9437, 34.0326, il: 'Kırıkkale'),
    _Sehir('Karakeçili', 39.5931, 33.3782, il: 'Kırıkkale'),
    _Sehir('Keskin', 39.6718, 33.6108, il: 'Kırıkkale'),
    _Sehir('Sulakyurt', 40.1585, 33.7181, il: 'Kırıkkale'),
    _Sehir('Yahşihan', 39.8489, 33.4524, il: 'Kırıkkale'),
    _Sehir('Çelebi', 39.4647, 33.5256, il: 'Kırıkkale'),
    _Sehir('Kırşehir', 39.1422, 34.1706, il: 'Kırşehir'),
    _Sehir('Akpınar', 39.452, 33.9602, il: 'Kırşehir'),
    _Sehir('Akçakent', 39.625, 34.0962, il: 'Kırşehir'),
    _Sehir('Boztepe', 39.2702, 34.2658, il: 'Kırşehir'),
    _Sehir('Kaman', 39.3589, 33.7234, il: 'Kırşehir'),
    _Sehir('Mucur', 39.0635, 34.3739, il: 'Kırşehir'),
    _Sehir('Çiçekdağı', 39.6017, 34.4181, il: 'Kırşehir'),
    _Sehir('Malatya', 38.355, 38.305, il: 'Malatya'),
    _Sehir('Akçadağ', 38.3444, 37.9684, il: 'Malatya'),
    _Sehir('Arapgir', 39.0428, 38.4884, il: 'Malatya'),
    _Sehir('Arguvan', 38.7827, 38.2648, il: 'Malatya'),
    _Sehir('Battalgazi', 38.425, 38.3654, il: 'Malatya'),
    _Sehir('Darende', 38.5567, 37.4906, il: 'Malatya'),
    _Sehir('Doğanyol', 38.3103, 39.0377, il: 'Malatya'),
    _Sehir('Doğanşehir', 38.0934, 37.8781, il: 'Malatya'),
    _Sehir('Hekimhan', 38.8165, 37.9308, il: 'Malatya'),
    _Sehir('Kale', 38.4237, 38.7731, il: 'Malatya'),
    _Sehir('Kuluncak', 38.8857, 37.6703, il: 'Malatya'),
    _Sehir('Pütürge', 38.1959, 38.8689, il: 'Malatya'),
    _Sehir('Yazıhan', 38.5958, 38.1801, il: 'Malatya'),
    _Sehir('Yeşilyurt', 38.2948, 38.2486, il: 'Malatya'),
    _Sehir('Manisa', 38.6136, 27.4269, il: 'Manisa'),
    _Sehir('Ahmetli', 38.6184, 28.6712, il: 'Manisa'),
    _Sehir('Akhisar', 38.9177, 27.8366, il: 'Manisa'),
    _Sehir('Alaşehir', 38.3545, 28.5165, il: 'Manisa'),
    _Sehir('Demirci', 39.0473, 28.6585, il: 'Manisa'),
    _Sehir('Gölmarmara', 38.7078, 27.917, il: 'Manisa'),
    _Sehir('Gördes', 38.933, 28.2887, il: 'Manisa'),
    _Sehir('Kula', 38.5466, 28.6441, il: 'Manisa'),
    _Sehir('Köprübaşı', 38.7503, 28.4024, il: 'Manisa'),
    _Sehir('Kırkağaç', 39.1054, 27.6733, il: 'Manisa'),
    _Sehir('Salihli', 38.4907, 28.1401, il: 'Manisa'),
    _Sehir('Saruhanlı', 38.7375, 27.5729, il: 'Manisa'),
    _Sehir('Sarıgöl', 38.2409, 28.6949, il: 'Manisa'),
    _Sehir('Selendi', 38.745, 28.8693, il: 'Manisa'),
    _Sehir('Soma', 39.1881, 27.61, il: 'Manisa'),
    _Sehir('Turgutlu', 38.5002, 27.7084, il: 'Manisa'),
    _Sehir('Yunusemre', 38.6166, 27.4196, il: 'Manisa'),
    _Sehir('Şehzadeler', 38.614, 27.4296, il: 'Manisa'),
    _Sehir('Mardin', 37.3111, 40.7436, il: 'Mardin'),
    _Sehir('Artuklu', 37.3111, 40.7436, il: 'Mardin'),
    _Sehir('Dargeçit', 37.5462, 41.7204, il: 'Mardin'),
    _Sehir('Derik', 37.3647, 40.2679, il: 'Mardin'),
    _Sehir('Kızıltepe', 37.1964, 40.5838, il: 'Mardin'),
    _Sehir('Mazıdağı', 37.4792, 40.4863, il: 'Mardin'),
    _Sehir('Midyat', 37.4154, 41.3718, il: 'Mardin'),
    _Sehir('Nusaybin', 37.0744, 41.2125, il: 'Mardin'),
    _Sehir('Savur', 37.5375, 40.887, il: 'Mardin'),
    _Sehir('Yeşilli', 37.3396, 40.823, il: 'Mardin'),
    _Sehir('Ömerli', 37.4031, 40.9548, il: 'Mardin'),
    _Sehir('Mersin', 36.8, 34.6333, il: 'Mersin'),
    _Sehir('Akdeniz', 36.7997, 34.6263, il: 'Mersin'),
    _Sehir('Anamur', 36.0773, 32.8329, il: 'Mersin'),
    _Sehir('Aydıncık', 36.1465, 33.3247, il: 'Mersin'),
    _Sehir('Bozyazı', 36.1048, 32.9754, il: 'Mersin'),
    _Sehir('Erdemli', 36.6083, 34.3114, il: 'Mersin'),
    _Sehir('Gülnar', 36.3379, 33.3996, il: 'Mersin'),
    _Sehir('Mezitli', 36.7493, 34.5305, il: 'Mersin'),
    _Sehir('Mut', 36.644, 33.4357, il: 'Mersin'),
    _Sehir('Silifke', 36.3764, 33.9257, il: 'Mersin'),
    _Sehir('Tarsus', 37.2569, 34.7672, il: 'Mersin'),
    _Sehir('Toroslar', 36.8166, 34.6145, il: 'Mersin'),
    _Sehir('Yenişehir', 36.8007, 34.5935, il: 'Mersin'),
    _Sehir('Çamlıyayla', 37.1696, 34.5946, il: 'Mersin'),
    _Sehir('Muğla', 37.2167, 28.3667, il: 'Muğla'),
    _Sehir('Bodrum', 37.0344, 27.4305, il: 'Muğla'),
    _Sehir('Dalaman', 36.7702, 28.7979, il: 'Muğla'),
    _Sehir('Datça', 36.7284, 27.6883, il: 'Muğla'),
    _Sehir('Fethiye', 36.6591, 29.1261, il: 'Muğla'),
    _Sehir('Kavaklıdere', 37.4454, 28.3661, il: 'Muğla'),
    _Sehir('Köyceğiz', 36.966, 28.6886, il: 'Muğla'),
    _Sehir('Marmaris', 36.8571, 28.2692, il: 'Muğla'),
    _Sehir('Menteşe', 37.4242, 28.4299, il: 'Muğla'),
    _Sehir('Milas', 37.3134, 27.7807, il: 'Muğla'),
    _Sehir('Ortaca', 36.8416, 28.7665, il: 'Muğla'),
    _Sehir('Seydikemer', 36.6481, 29.362, il: 'Muğla'),
    _Sehir('Ula', 37.1022, 28.4178, il: 'Muğla'),
    _Sehir('Yatağan', 37.3434, 28.1401, il: 'Muğla'),
    _Sehir('Muş', 38.7444, 41.4961, il: 'Muş'),
    _Sehir('Bulanık', 39.0966, 42.2681, il: 'Muş'),
    _Sehir('Hasköy', 38.6843, 41.6908, il: 'Muş'),
    _Sehir('Korkut', 38.7386, 41.7858, il: 'Muş'),
    _Sehir('Malazgirt', 39.1461, 42.541, il: 'Muş'),
    _Sehir('Varto', 39.1735, 41.4578, il: 'Muş'),
    _Sehir('Nevşehir', 38.6244, 34.7231, il: 'Nevşehir'),
    _Sehir('Acıgöl', 38.5506, 34.5087, il: 'Nevşehir'),
    _Sehir('Avanos', 38.7108, 34.8421, il: 'Nevşehir'),
    _Sehir('Derinkuyu', 38.3745, 34.7334, il: 'Nevşehir'),
    _Sehir('Gülşehir', 38.7426, 34.6192, il: 'Nevşehir'),
    _Sehir('Hacıbektaş', 38.9429, 34.5609, il: 'Nevşehir'),
    _Sehir('Kozaklı', 39.2146, 34.8525, il: 'Nevşehir'),
    _Sehir('Ürgüp', 38.6312, 34.9122, il: 'Nevşehir'),
    _Sehir('Niğde', 37.9667, 34.6833, il: 'Niğde'),
    _Sehir('Altunhisar', 37.998, 34.3712, il: 'Niğde'),
    _Sehir('Bor', 37.894, 34.5618, il: 'Niğde'),
    _Sehir('Ulukışla', 37.5465, 34.4843, il: 'Niğde'),
    _Sehir('Çamardı', 37.8335, 34.9857, il: 'Niğde'),
    _Sehir('Çiftlik', 38.1751, 34.4848, il: 'Niğde'),
    _Sehir('Ordu', 40.9833, 37.8833, il: 'Ordu'),
    _Sehir('Akkuş', 40.7913, 37.0183, il: 'Ordu'),
    _Sehir('Altınordu', 40.9833, 37.8833, il: 'Ordu'),
    _Sehir('Aybastı', 40.6845, 37.3988, il: 'Ordu'),
    _Sehir('Fatsa', 41.0312, 37.5004, il: 'Ordu'),
    _Sehir('Gölköy', 40.6877, 37.6176, il: 'Ordu'),
    _Sehir('Gülyalı', 40.9668, 38.0562, il: 'Ordu'),
    _Sehir('Gürgentepe', 40.7914, 37.6009, il: 'Ordu'),
    _Sehir('Kabadüz', 40.8587, 37.8896, il: 'Ordu'),
    _Sehir('Kabataş', 40.7507, 37.4484, il: 'Ordu'),
    _Sehir('Korgan', 40.8286, 37.3446, il: 'Ordu'),
    _Sehir('Kumru', 40.8728, 37.2615, il: 'Ordu'),
    _Sehir('Mesudiye', 40.4633, 37.7736, il: 'Ordu'),
    _Sehir('Perşembe', 41.0671, 37.7735, il: 'Ordu'),
    _Sehir('Ulubey', 40.873, 37.7585, il: 'Ordu'),
    _Sehir('Çamaş', 40.9035, 37.5275, il: 'Ordu'),
    _Sehir('Çatalpınar', 40.8797, 37.4535, il: 'Ordu'),
    _Sehir('Çaybaşı', 41.0174, 37.0985, il: 'Ordu'),
    _Sehir('Ünye', 41.1272, 37.2886, il: 'Ordu'),
    _Sehir('İkizce', 41.0598, 37.0801, il: 'Ordu'),
    _Sehir('Osmaniye', 37.0667, 36.25, il: 'Osmaniye'),
    _Sehir('Bahçe', 37.1966, 36.5726, il: 'Osmaniye'),
    _Sehir('Düziçi', 37.2402, 36.4533, il: 'Osmaniye'),
    _Sehir('Hasanbeyli', 37.1317, 36.553, il: 'Osmaniye'),
    _Sehir('Kadirli', 37.374, 36.0974, il: 'Osmaniye'),
    _Sehir('Sumbas', 37.4473, 36.0276, il: 'Osmaniye'),
    _Sehir('Toprakkale', 37.0624, 36.1452, il: 'Osmaniye'),
    _Sehir('Rize', 41.0208, 40.5236, il: 'Rize'),
    _Sehir('Ardeşen', 41.1918, 40.9891, il: 'Rize'),
    _Sehir('Derepazarı', 41.024, 40.4218, il: 'Rize'),
    _Sehir('Fındıklı', 41.2707, 41.1401, il: 'Rize'),
    _Sehir('Güneysu', 40.9782, 40.6126, il: 'Rize'),
    _Sehir('Hemşin', 41.0482, 40.8991, il: 'Rize'),
    _Sehir('Kalkandere', 40.9253, 40.4434, il: 'Rize'),
    _Sehir('Pazar', 41.1807, 40.8868, il: 'Rize'),
    _Sehir('Çamlıhemşin', 41.047, 41.0029, il: 'Rize'),
    _Sehir('Çayeli', 41.0902, 40.7275, il: 'Rize'),
    _Sehir('İkizdere', 40.7752, 40.562, il: 'Rize'),
    _Sehir('İyidere', 41.0122, 40.3606, il: 'Rize'),
    _Sehir('Sakarya', 40.7667, 30.4167, il: 'Sakarya'),
    _Sehir('Adapazarı', 40.7667, 30.4167, il: 'Sakarya'),
    _Sehir('Akyazı', 40.6838, 30.6253, il: 'Sakarya'),
    _Sehir('Arifiye', 40.7139, 30.3625, il: 'Sakarya'),
    _Sehir('Erenler', 40.7513, 30.414, il: 'Sakarya'),
    _Sehir('Ferizli', 40.9397, 30.4884, il: 'Sakarya'),
    _Sehir('Geyve', 40.5085, 30.2901, il: 'Sakarya'),
    _Sehir('Hendek', 40.7951, 30.7447, il: 'Sakarya'),
    _Sehir('Karapürçek', 40.6429, 30.5401, il: 'Sakarya'),
    _Sehir('Karasu', 41.0956, 30.6924, il: 'Sakarya'),
    _Sehir('Kaynarca', 41.0333, 30.3077, il: 'Sakarya'),
    _Sehir('Kocaali', 41.0555, 30.8509, il: 'Sakarya'),
    _Sehir('Pamukova', 40.5063, 30.1691, il: 'Sakarya'),
    _Sehir('Sapanca', 40.6897, 30.2614, il: 'Sakarya'),
    _Sehir('Serdivan', 40.7412, 30.3478, il: 'Sakarya'),
    _Sehir('Söğütlü', 40.9034, 30.4717, il: 'Sakarya'),
    _Sehir('Taraklı', 40.3973, 30.4925, il: 'Sakarya'),
    _Sehir('Samsun', 41.2864, 36.3314, il: 'Samsun'),
    _Sehir('19 Mayıs', 41.2864, 36.3314, il: 'Samsun'),
    _Sehir('Alaçam', 41.605, 35.5985, il: 'Samsun'),
    _Sehir('Asarcık', 41.037, 36.2346, il: 'Samsun'),
    _Sehir('Atakum', 41.3284, 36.2848, il: 'Samsun'),
    _Sehir('Ayvacık', 40.9896, 36.6308, il: 'Samsun'),
    _Sehir('Bafra', 41.5627, 35.9059, il: 'Samsun'),
    _Sehir('Canik', 41.2678, 36.36, il: 'Samsun'),
    _Sehir('Havza', 40.9683, 35.667, il: 'Samsun'),
    _Sehir('Kavak', 41.0791, 36.0424, il: 'Samsun'),
    _Sehir('Ladik', 40.912, 35.8948, il: 'Samsun'),
    _Sehir('Salıpazarı', 41.0823, 36.8253, il: 'Samsun'),
    _Sehir('Tekkeköy', 41.2125, 36.4589, il: 'Samsun'),
    _Sehir('Terme', 41.2089, 36.9718, il: 'Samsun'),
    _Sehir('Vezirköprü', 41.1431, 35.4606, il: 'Samsun'),
    _Sehir('Yakakent', 41.6312, 35.5305, il: 'Samsun'),
    _Sehir('Çarşamba', 41.1995, 36.7219, il: 'Samsun'),
    _Sehir('İlkadım', 41.2944, 36.3289, il: 'Samsun'),
    _Sehir('Siirt', 37.9444, 41.9333, il: 'Siirt'),
    _Sehir('Baykan', 38.1626, 41.7852, il: 'Siirt'),
    _Sehir('Eruh', 37.7505, 42.1799, il: 'Siirt'),
    _Sehir('Kurtalan', 37.9269, 41.7028, il: 'Siirt'),
    _Sehir('Pervari', 37.9326, 42.5476, il: 'Siirt'),
    _Sehir('Tillo', 37.9502, 42.0118, il: 'Siirt'),
    _Sehir('Şirvan', 38.0622, 42.0293, il: 'Siirt'),
    _Sehir('Sinop', 42.0236, 35.1531, il: 'Sinop'),
    _Sehir('Ayancık', 41.9458, 34.5884, il: 'Sinop'),
    _Sehir('Boyabat', 41.4661, 34.7711, il: 'Sinop'),
    _Sehir('Dikmen', 41.6516, 35.2635, il: 'Sinop'),
    _Sehir('Durağan', 41.417, 35.0521, il: 'Sinop'),
    _Sehir('Erfelek', 41.8801, 34.9095, il: 'Sinop'),
    _Sehir('Gerze', 41.8006, 35.192, il: 'Sinop'),
    _Sehir('Saraydüzü', 41.3288, 34.8467, il: 'Sinop'),
    _Sehir('Türkeli', 41.9484, 34.337, il: 'Sinop'),
    _Sehir('Sivas', 39.7472, 37.0175, il: 'Sivas'),
    _Sehir('Akıncılar', 40.0789, 38.3464, il: 'Sivas'),
    _Sehir('Altınyayla', 39.2735, 36.7458, il: 'Sivas'),
    _Sehir('Divriği', 39.3749, 38.1185, il: 'Sivas'),
    _Sehir('Doğanşar', 40.214, 37.5376, il: 'Sivas'),
    _Sehir('Gemerek', 39.1849, 36.0717, il: 'Sivas'),
    _Sehir('Gölova', 40.0617, 38.6084, il: 'Sivas'),
    _Sehir('Gürün', 38.7213, 37.2712, il: 'Sivas'),
    _Sehir('Hafik', 39.856, 37.3896, il: 'Sivas'),
    _Sehir('Kangal', 39.2359, 37.3888, il: 'Sivas'),
    _Sehir('Koyulhisar', 40.3015, 37.8322, il: 'Sivas'),
    _Sehir('Suşehri', 40.1638, 38.0907, il: 'Sivas'),
    _Sehir('Ulaş', 39.4446, 37.041, il: 'Sivas'),
    _Sehir('Yıldızeli', 39.8667, 36.6004, il: 'Sivas'),
    _Sehir('Zara', 39.8984, 37.7572, il: 'Sivas'),
    _Sehir('İmranlı', 39.8754, 38.1125, il: 'Sivas'),
    _Sehir('Şarkışla', 39.3507, 36.4078, il: 'Sivas'),
    _Sehir('Tekirdağ', 40.9833, 27.5167, il: 'Tekirdağ'),
    _Sehir('Ergene', 41.2365, 27.7088, il: 'Tekirdağ'),
    _Sehir('Hayrabolu', 41.2135, 27.1068, il: 'Tekirdağ'),
    _Sehir('Kapaklı', 41.3244, 27.9774, il: 'Tekirdağ'),
    _Sehir('Malkara', 40.8938, 26.9039, il: 'Tekirdağ'),
    _Sehir('Marmaraereğlisi', 40.9693, 27.9548, il: 'Tekirdağ'),
    _Sehir('Muratlı', 41.1726, 27.4963, il: 'Tekirdağ'),
    _Sehir('Saray', 41.4411, 27.9216, il: 'Tekirdağ'),
    _Sehir('Süleymanpaşa', 40.9833, 27.5167, il: 'Tekirdağ'),
    _Sehir('Çerkezköy', 41.2824, 28.0006, il: 'Tekirdağ'),
    _Sehir('Çorlu', 41.1558, 27.8137, il: 'Tekirdağ'),
    _Sehir('Şarköy', 40.6152, 27.1136, il: 'Tekirdağ'),
    _Sehir('Tokat', 40.3167, 36.55, il: 'Tokat'),
    _Sehir('Almus', 40.3761, 36.9035, il: 'Tokat'),
    _Sehir('Artova', 40.118, 36.3014, il: 'Tokat'),
    _Sehir('Başçiftlik', 40.547, 37.1682, il: 'Tokat'),
    _Sehir('Erbaa', 40.6727, 36.5712, il: 'Tokat'),
    _Sehir('Niksar', 40.5902, 36.9512, il: 'Tokat'),
    _Sehir('Pazar', 40.2773, 36.2847, il: 'Tokat'),
    _Sehir('Reşadiye', 40.3924, 37.336, il: 'Tokat'),
    _Sehir('Sulusaray', 39.9972, 36.0845, il: 'Tokat'),
    _Sehir('Turhal', 40.3862, 36.0878, il: 'Tokat'),
    _Sehir('Yeşilyurt', 40.0078, 36.221, il: 'Tokat'),
    _Sehir('Zile', 40.3018, 35.8867, il: 'Tokat'),
    _Sehir('Trabzon', 41.0, 39.7333, il: 'Trabzon'),
    _Sehir('Akçaabat', 41.022, 39.5709, il: 'Trabzon'),
    _Sehir('Araklı', 40.9397, 40.0552, il: 'Trabzon'),
    _Sehir('Arsin', 40.9546, 39.9375, il: 'Trabzon'),
    _Sehir('Beşikdüzü', 41.0527, 39.2295, il: 'Trabzon'),
    _Sehir('Dernekpazarı', 40.7991, 40.2478, il: 'Trabzon'),
    _Sehir('Düzköy', 40.8741, 39.4252, il: 'Trabzon'),
    _Sehir('Hayrat', 40.8888, 40.3675, il: 'Trabzon'),
    _Sehir('Köprübaşı', 40.8085, 40.1235, il: 'Trabzon'),
    _Sehir('Maçka', 40.8142, 39.6107, il: 'Trabzon'),
    _Sehir('Of', 40.9444, 40.2647, il: 'Trabzon'),
    _Sehir('Ortahisar', 41.0062, 39.7168, il: 'Trabzon'),
    _Sehir('Sürmene', 40.9114, 40.1188, il: 'Trabzon'),
    _Sehir('Tonya', 40.8865, 39.2904, il: 'Trabzon'),
    _Sehir('Vakfıkebir', 41.0458, 39.279, il: 'Trabzon'),
    _Sehir('Yomra', 40.954, 39.867, il: 'Trabzon'),
    _Sehir('Çarşıbaşı', 41.0822, 39.3812, il: 'Trabzon'),
    _Sehir('Çaykara', 40.7485, 40.2424, il: 'Trabzon'),
    _Sehir('Şalpazarı', 40.942, 39.1945, il: 'Trabzon'),
    _Sehir('Tunceli', 39.1167, 39.5333, il: 'Tunceli'),
    _Sehir('Hozat', 39.1082, 39.2189, il: 'Tunceli'),
    _Sehir('Mazgirt', 39.0185, 39.6051, il: 'Tunceli'),
    _Sehir('Nazımiye', 39.1812, 39.8285, il: 'Tunceli'),
    _Sehir('Ovacık', 39.3582, 39.2165, il: 'Tunceli'),
    _Sehir('Pertek', 38.8678, 39.3246, il: 'Tunceli'),
    _Sehir('Pülümür', 39.4865, 39.8954, il: 'Tunceli'),
    _Sehir('Çemişgezek', 39.0628, 38.9121, il: 'Tunceli'),
    _Sehir('Uşak', 38.6833, 29.4167, il: 'Uşak'),
    _Sehir('Banaz', 38.7398, 29.7532, il: 'Uşak'),
    _Sehir('Eşme', 38.3999, 28.9714, il: 'Uşak'),
    _Sehir('Karahallı', 38.3199, 29.5315, il: 'Uşak'),
    _Sehir('Sivaslı', 38.4999, 29.6839, il: 'Uşak'),
    _Sehir('Ulubey', 38.4217, 29.2905, il: 'Uşak'),
    _Sehir('Van', 38.5, 43.4, il: 'Van'),
    _Sehir('Bahçesaray', 38.1266, 42.8059, il: 'Van'),
    _Sehir('Başkale', 38.0473, 44.0157, il: 'Van'),
    _Sehir('Edremit', 38.4228, 43.2426, il: 'Van'),
    _Sehir('Erciş', 39.0291, 43.3591, il: 'Van'),
    _Sehir('Gevaş', 38.2978, 43.1055, il: 'Van'),
    _Sehir('Gürpınar', 38.3241, 43.4092, il: 'Van'),
    _Sehir('Muradiye', 38.9946, 43.7658, il: 'Van'),
    _Sehir('Saray', 38.6505, 44.1701, il: 'Van'),
    _Sehir('Tuşba', 38.5081, 43.3671, il: 'Van'),
    _Sehir('Çaldıran', 39.1392, 43.9073, il: 'Van'),
    _Sehir('Çatak', 38.0081, 43.0613, il: 'Van'),
    _Sehir('Özalp', 38.6569, 43.988, il: 'Van'),
    _Sehir('İpekyolu', 38.4963, 43.3712, il: 'Van'),
    _Sehir('Yalova', 40.65, 29.2667, il: 'Yalova'),
    _Sehir('Altınova', 40.6966, 29.5101, il: 'Yalova'),
    _Sehir('Armutlu', 40.5188, 28.8294, il: 'Yalova'),
    _Sehir('Termal', 40.6068, 29.1749, il: 'Yalova'),
    _Sehir('Çiftlikköy', 40.6632, 29.3161, il: 'Yalova'),
    _Sehir('Çınarcık', 40.6452, 29.1192, il: 'Yalova'),
    _Sehir('Yozgat', 39.8167, 34.8167, il: 'Yozgat'),
    _Sehir('Akdağmadeni', 39.6602, 35.8823, il: 'Yozgat'),
    _Sehir('Aydıncık', 40.1286, 35.2863, il: 'Yozgat'),
    _Sehir('Boğazlıyan', 39.1902, 35.2452, il: 'Yozgat'),
    _Sehir('Kadışehri', 39.9975, 35.7916, il: 'Yozgat'),
    _Sehir('Saraykent', 39.6928, 35.51, il: 'Yozgat'),
    _Sehir('Sarıkaya', 39.4937, 35.3755, il: 'Yozgat'),
    _Sehir('Sorgun', 39.8128, 35.1904, il: 'Yozgat'),
    _Sehir('Yenifakılı', 39.2129, 35.0027, il: 'Yozgat'),
    _Sehir('Yerköy', 39.6416, 34.4694, il: 'Yozgat'),
    _Sehir('Çandır', 39.2434, 35.5172, il: 'Yozgat'),
    _Sehir('Çayıralan', 39.3049, 35.6445, il: 'Yozgat'),
    _Sehir('Çekerek', 40.0711, 35.4975, il: 'Yozgat'),
    _Sehir('Şefaatli', 39.5005, 34.7582, il: 'Yozgat'),
    _Sehir('Zonguldak', 41.45, 31.8, il: 'Zonguldak'),
    _Sehir('Alaplı', 41.1827, 31.3845, il: 'Zonguldak'),
    _Sehir('Devrek', 41.2212, 31.9546, il: 'Zonguldak'),
    _Sehir('Ereğli', 41.45, 31.8, il: 'Zonguldak'),
    _Sehir('Gökçebey', 41.306, 32.1432, il: 'Zonguldak'),
    _Sehir('Kilimli', 41.4842, 31.8403, il: 'Zonguldak'),
    _Sehir('Kozlu', 41.45, 31.8, il: 'Zonguldak'),
    _Sehir('Çaycuma', 41.4286, 32.0772, il: 'Zonguldak'),
    _Sehir('Çanakkale', 40.1556, 26.4144, il: 'Çanakkale'),
    _Sehir('Ayvacık', 39.6038, 26.4019, il: 'Çanakkale'),
    _Sehir('Bayramiç', 39.8095, 26.612, il: 'Çanakkale'),
    _Sehir('Biga', 40.2265, 27.2436, il: 'Çanakkale'),
    _Sehir('Bozcaada', 39.8329, 26.0447, il: 'Çanakkale'),
    _Sehir('Eceabat', 40.1843, 26.3594, il: 'Çanakkale'),
    _Sehir('Ezine', 39.7871, 26.3359, il: 'Çanakkale'),
    _Sehir('Gelibolu', 40.414, 26.67, il: 'Çanakkale'),
    _Sehir('Gökçeada', 40.194, 25.9047, il: 'Çanakkale'),
    _Sehir('Lapseki', 40.3455, 26.6843, il: 'Çanakkale'),
    _Sehir('Yenice', 39.9295, 27.2593, il: 'Çanakkale'),
    _Sehir('Çan', 40.0282, 27.0466, il: 'Çanakkale'),
    _Sehir('Çankırı', 40.6, 33.6167, il: 'Çankırı'),
    _Sehir('Atkaracalar', 40.8155, 33.0755, il: 'Çankırı'),
    _Sehir('Bayramören', 40.9437, 33.2058, il: 'Çankırı'),
    _Sehir('Eldivan', 40.529, 33.4997, il: 'Çankırı'),
    _Sehir('Ilgaz', 40.9231, 33.6248, il: 'Çankırı'),
    _Sehir('Korgun', 40.7359, 33.5182, il: 'Çankırı'),
    _Sehir('Kurşunlu', 40.8403, 33.2612, il: 'Çankırı'),
    _Sehir('Kızılırmak', 40.3473, 33.9869, il: 'Çankırı'),
    _Sehir('Orta', 40.6236, 33.1092, il: 'Çankırı'),
    _Sehir('Yapraklı', 40.7575, 33.779, il: 'Çankırı'),
    _Sehir('Çerkeş', 40.8113, 32.8911, il: 'Çankırı'),
    _Sehir('Şabanözü', 40.4841, 33.2825, il: 'Çankırı'),
    _Sehir('Çorum', 40.5506, 34.9556, il: 'Çorum'),
    _Sehir('Alaca', 40.1693, 34.8418, il: 'Çorum'),
    _Sehir('Bayat', 40.6445, 34.2629, il: 'Çorum'),
    _Sehir('Boğazkale', 40.0216, 34.6093, il: 'Çorum'),
    _Sehir('Dodurga', 40.8588, 34.8089, il: 'Çorum'),
    _Sehir('Kargı', 41.1345, 34.4872, il: 'Çorum'),
    _Sehir('Laçin', 40.7706, 34.8875, il: 'Çorum'),
    _Sehir('Mecitözü', 40.5205, 35.2953, il: 'Çorum'),
    _Sehir('Ortaköy', 40.162, 35.162, il: 'Çorum'),
    _Sehir('Osmancık', 40.969, 34.8001, il: 'Çorum'),
    _Sehir('Oğuzlar', 40.7543, 34.7048, il: 'Çorum'),
    _Sehir('Sungurlu', 40.1627, 34.3737, il: 'Çorum'),
    _Sehir('Uğurludağ', 40.4454, 34.4516, il: 'Çorum'),
    _Sehir('İskilip', 40.7306, 34.471, il: 'Çorum'),
    _Sehir('İstanbul', 41.0138, 28.9497, il: 'İstanbul'),
    _Sehir('Adalar', 40.8747, 29.1294, il: 'İstanbul'),
    _Sehir('Arnavutköy', 41.1864, 28.7389, il: 'İstanbul'),
    _Sehir('Ataşehir', 40.9833, 29.1278, il: 'İstanbul'),
    _Sehir('Avcılar', 40.9792, 28.7214, il: 'İstanbul'),
    _Sehir('Bahçelievler', 40.9977, 28.8506, il: 'İstanbul'),
    _Sehir('Bakırköy', 40.9804, 28.8724, il: 'İstanbul'),
    _Sehir('Bayrampaşa', 41.0349, 28.9122, il: 'İstanbul'),
    _Sehir('Bağcılar', 41.0341, 28.833, il: 'İstanbul'),
    _Sehir('Başakşehir', 41.0837, 28.8169, il: 'İstanbul'),
    _Sehir('Beykoz', 41.1271, 29.0978, il: 'İstanbul'),
    _Sehir('Beylikdüzü', 41.0133, 28.6489, il: 'İstanbul'),
    _Sehir('Beyoğlu', 41.0371, 28.9774, il: 'İstanbul'),
    _Sehir('Beşiktaş', 41.0441, 29.0017, il: 'İstanbul'),
    _Sehir('Büyükçekmece', 41.0248, 28.5854, il: 'İstanbul'),
    _Sehir('Esenler', 41.0542, 28.8676, il: 'İstanbul'),
    _Sehir('Esenyurt', 41.0412, 28.6939, il: 'İstanbul'),
    _Sehir('Eyüpsultan', 41.0138, 28.9497, il: 'İstanbul'),
    _Sehir('Fatih', 41.0203, 28.9339, il: 'İstanbul'),
    _Sehir('Gaziosmanpaşa', 41.0576, 28.9153, il: 'İstanbul'),
    _Sehir('Güngören', 41.0105, 28.8741, il: 'İstanbul'),
    _Sehir('Kadıköy', 40.9903, 29.0205, il: 'İstanbul'),
    _Sehir('Kartal', 40.8999, 29.1936, il: 'İstanbul'),
    _Sehir('Kağıthane', 41.0717, 28.9646, il: 'İstanbul'),
    _Sehir('Küçükçekmece', 41.0092, 28.7757, il: 'İstanbul'),
    _Sehir('Maltepe', 40.9339, 29.165, il: 'İstanbul'),
    _Sehir('Pendik', 40.8796, 29.258, il: 'İstanbul'),
    _Sehir('Sancaktepe', 41.009, 29.2109, il: 'İstanbul'),
    _Sehir('Sarıyer', 41.1664, 29.05, il: 'İstanbul'),
    _Sehir('Silivri', 41.0737, 28.2479, il: 'İstanbul'),
    _Sehir('Sultanbeyli', 40.9684, 29.262, il: 'İstanbul'),
    _Sehir('Sultangazi', 41.107, 28.8714, il: 'İstanbul'),
    _Sehir('Tuzla', 40.8144, 29.3094, il: 'İstanbul'),
    _Sehir('Zeytinburnu', 40.991, 28.8968, il: 'İstanbul'),
    _Sehir('Çatalca', 41.1421, 28.4575, il: 'İstanbul'),
    _Sehir('Çekmeköy', 41.0323, 29.1695, il: 'İstanbul'),
    _Sehir('Ümraniye', 41.0338, 29.1013, il: 'İstanbul'),
    _Sehir('Üsküdar', 41.0327, 29.0319, il: 'İstanbul'),
    _Sehir('Şile', 41.1749, 29.6096, il: 'İstanbul'),
    _Sehir('Şişli', 41.0604, 28.9878, il: 'İstanbul'),
    _Sehir('İzmir', 38.4188, 27.1287, il: 'İzmir'),
    _Sehir('Aliağa', 38.7996, 26.9707, il: 'İzmir'),
    _Sehir('Balçova', 38.3891, 27.05, il: 'İzmir'),
    _Sehir('Bayraklı', 38.4612, 27.1881, il: 'İzmir'),
    _Sehir('Bayındır', 38.2178, 27.6478, il: 'İzmir'),
    _Sehir('Bergama', 39.1214, 27.1799, il: 'İzmir'),
    _Sehir('Beydağ', 38.0847, 28.2106, il: 'İzmir'),
    _Sehir('Bornova', 38.471, 27.2177, il: 'İzmir'),
    _Sehir('Buca', 38.3855, 27.1747, il: 'İzmir'),
    _Sehir('Dikili', 39.0749, 26.8892, il: 'İzmir'),
    _Sehir('Foça', 38.6704, 26.7579, il: 'İzmir'),
    _Sehir('Gaziemir', 38.3253, 27.1219, il: 'İzmir'),
    _Sehir('Güzelbahçe', 38.3626, 26.8825, il: 'İzmir'),
    _Sehir('Karabağlar', 38.3968, 27.1307, il: 'İzmir'),
    _Sehir('Karaburun', 38.6383, 26.5127, il: 'İzmir'),
    _Sehir('Karşıyaka', 38.4555, 27.1199, il: 'İzmir'),
    _Sehir('Kemalpaşa', 38.4275, 27.4188, il: 'İzmir'),
    _Sehir('Kiraz', 38.2302, 28.2064, il: 'İzmir'),
    _Sehir('Konak', 38.4177, 27.1283, il: 'İzmir'),
    _Sehir('Kınık', 39.0859, 27.3818, il: 'İzmir'),
    _Sehir('Menderes', 38.2517, 27.1327, il: 'İzmir'),
    _Sehir('Menemen', 38.6104, 27.0697, il: 'İzmir'),
    _Sehir('Narlıdere', 38.3967, 26.997, il: 'İzmir'),
    _Sehir('Seferihisar', 38.1952, 26.8344, il: 'İzmir'),
    _Sehir('Selçuk', 37.9508, 27.37, il: 'İzmir'),
    _Sehir('Tire', 38.0895, 27.7318, il: 'İzmir'),
    _Sehir('Torbalı', 38.1558, 27.3646, il: 'İzmir'),
    _Sehir('Urla', 38.325, 26.7668, il: 'İzmir'),
    _Sehir('Çeşme', 38.3243, 26.3032, il: 'İzmir'),
    _Sehir('Çiğli', 38.494, 26.9617, il: 'İzmir'),
    _Sehir('Ödemiş', 38.2283, 27.9748, il: 'İzmir'),
    _Sehir('Şanlıurfa', 37.15, 38.8, il: 'Şanlıurfa'),
    _Sehir('Akçakale', 36.7133, 38.9484, il: 'Şanlıurfa'),
    _Sehir('Birecik', 37.025, 37.9775, il: 'Şanlıurfa'),
    _Sehir('Bozova', 37.3615, 38.5265, il: 'Şanlıurfa'),
    _Sehir('Ceylanpınar', 36.8527, 40.0479, il: 'Şanlıurfa'),
    _Sehir('Eyyübiye', 37.1424, 38.7885, il: 'Şanlıurfa'),
    _Sehir('Halfeti', 37.2482, 37.8685, il: 'Şanlıurfa'),
    _Sehir('Haliliye', 37.1786, 38.7689, il: 'Şanlıurfa'),
    _Sehir('Harran', 36.8631, 39.0243, il: 'Şanlıurfa'),
    _Sehir('Hilvan', 37.5852, 38.9552, il: 'Şanlıurfa'),
    _Sehir('Karaköprü', 37.2127, 38.7992, il: 'Şanlıurfa'),
    _Sehir('Siverek', 37.7546, 39.3168, il: 'Şanlıurfa'),
    _Sehir('Suruç', 36.9751, 38.4243, il: 'Şanlıurfa'),
    _Sehir('Viranşehir', 37.2359, 39.7612, il: 'Şanlıurfa'),
    _Sehir('Şırnak', 37.5167, 42.4667, il: 'Şırnak'),
    _Sehir('Beytüşşebap', 37.57, 43.164, il: 'Şırnak'),
    _Sehir('Cizre', 37.3323, 42.1855, il: 'Şırnak'),
    _Sehir('Güçlükonak', 37.4727, 41.9126, il: 'Şırnak'),
    _Sehir('Silopi', 37.2487, 42.4713, il: 'Şırnak'),
    _Sehir('Uludere', 37.4453, 42.8567, il: 'Şırnak'),
    _Sehir('İdil', 37.3402, 41.8934, il: 'Şırnak'),
  ];
  static const List<String> _iller = [
    'Adana',
    'Adıyaman',
    'Afyonkarahisar',
    'Aksaray',
    'Amasya',
    'Ankara',
    'Antalya',
    'Ardahan',
    'Artvin',
    'Aydın',
    'Ağrı',
    'Balıkesir',
    'Bartın',
    'Batman',
    'Bayburt',
    'Bilecik',
    'Bingöl',
    'Bitlis',
    'Bolu',
    'Burdur',
    'Bursa',
    'Denizli',
    'Diyarbakır',
    'Düzce',
    'Edirne',
    'Elazığ',
    'Erzincan',
    'Erzurum',
    'Eskişehir',
    'Gaziantep',
    'Giresun',
    'Gümüşhane',
    'Hakkari',
    'Hatay',
    'Isparta',
    'Iğdır',
    'Kahramanmaraş',
    'Karabük',
    'Karaman',
    'Kars',
    'Kastamonu',
    'Kayseri',
    'Kilis',
    'Kocaeli',
    'Konya',
    'Kütahya',
    'Kırklareli',
    'Kırıkkale',
    'Kırşehir',
    'Malatya',
    'Manisa',
    'Mardin',
    'Mersin',
    'Muğla',
    'Muş',
    'Nevşehir',
    'Niğde',
    'Ordu',
    'Osmaniye',
    'Rize',
    'Sakarya',
    'Samsun',
    'Siirt',
    'Sinop',
    'Sivas',
    'Tekirdağ',
    'Tokat',
    'Trabzon',
    'Tunceli',
    'Uşak',
    'Van',
    'Yalova',
    'Yozgat',
    'Zonguldak',
    'Çanakkale',
    'Çankırı',
    'Çorum',
    'İstanbul',
    'İzmir',
    'Şanlıurfa',
    'Şırnak',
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
    'Huzur Camii',
    'Kâbe-i Muazzama',
    'Mescid-i Nebevî',
    'Altın Analog',
  ];
  static const _kadranArkaPlanlar = [
    'assets/bg_huzur.jpg',
    'assets/bg_kabe.jpg',
    'assets/bg_medine.jpg',
    'assets/bg_huzur.jpg',
  ];
  final Set<String> _kilinanlar = {};
  DateTime _simdi = DateTime.now();
  Timer? _timer;
  static const int _mevcutWatchBuild = 15;
  static const String _versionUrl =
      'https://akersan1999-rgb.github.io/huzur-vakti-gizlilik/version.json';
  bool _oncekiHizali = false;
  String? _secilenIl;
  bool _camilerYukleniyor = false;
  String? _camilerHata;
  String _camilerSonKonum = '';
  List<_YakinCami> _yakinCamiler = [];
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
        _kadranModeli = (prefs.getInt('wear_kadran_modeli') ?? 0).clamp(0, _kadranAdlari.length - 1);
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

  double _haversineM(double lat1, double lng1, double lat2, double lng2) {
    const r = 6371000.0;
    final dLat = (lat2 - lat1) * math.pi / 180.0;
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final a = math.sin(dLat / 2) * math.sin(dLat / 2) +
        math.cos(lat1 * math.pi / 180.0) *
            math.cos(lat2 * math.pi / 180.0) *
            math.sin(dLng / 2) *
            math.sin(dLng / 2);
    return r * 2 * math.atan2(math.sqrt(a), math.sqrt(1 - a));
  }

  String _yonBul(double lat1, double lng1, double lat2, double lng2) {
    final dLng = (lng2 - lng1) * math.pi / 180.0;
    final y = math.sin(dLng) * math.cos(lat2 * math.pi / 180.0);
    final x = math.cos(lat1 * math.pi / 180.0) * math.sin(lat2 * math.pi / 180.0) -
        math.sin(lat1 * math.pi / 180.0) * math.cos(lat2 * math.pi / 180.0) * math.cos(dLng);
    final brng = (math.atan2(y, x) * 180.0 / math.pi + 360.0) % 360.0;
    const yonler = ['K', 'KD', 'D', 'GD', 'G', 'GB', 'B', 'KB'];
    return yonler[((brng + 22.5) ~/ 45) % 8];
  }

  Future<void> _yakinCamileriYukle({bool zorla = false}) async {
    final s = _sehirler[_sehirIdx];
    final anahtar = '${s.lat.toStringAsFixed(3)},${s.lng.toStringAsFixed(3)}';
    if (!zorla && _camilerSonKonum == anahtar && _yakinCamiler.isNotEmpty) return;

    // Önce yerel önbellekten hızlı yükle (varsa)
    if (!zorla) {
      try {
        final prefs = await SharedPreferences.getInstance();
        final cached = prefs.getString('wear_camiler_$anahtar');
        if (cached != null && cached.isNotEmpty) {
          final raw = jsonDecode(cached) as List;
          final onbellek = raw
              .whereType<Map>()
              .map((m) => _YakinCami(
                    (m['a'] ?? 'Cami').toString(),
                    ((m['m'] as num?) ?? 0).toDouble(),
                    (m['y'] ?? 'K').toString(),
                  ))
              .toList();
          if (onbellek.isNotEmpty && mounted) {
            setState(() {
              _yakinCamiler = onbellek;
              _camilerSonKonum = anahtar;
              _camilerYukleniyor = false;
              _camilerHata = null;
            });
            return;
          }
        }
      } catch (_) {}
    }

    if (mounted) {
      setState(() {
        _camilerYukleniyor = true;
        _camilerHata = null;
      });
    }

    final liste = <_YakinCami>[];
    final gorulen = <String>{};
    const headers = {'User-Agent': 'HuzurVaktiSaat/4.5 (WearOS; +https://github.com/akersan1999-rgb)'};

    // 1. Aşama: OpenStreetMap Overpass (gerçek cami etiketi: place_of_worship + muslim)
    final q =
        '[out:json][timeout:10];(node["amenity"="place_of_worship"]["religion"="muslim"](around:4000,${s.lat},${s.lng});way["amenity"="place_of_worship"]["religion"="muslim"](around:4000,${s.lat},${s.lng}););out center 25;';
    const sunucular = [
      'https://maps.mail.ru/osm/tools/overpass/api/interpreter',
      'https://overpass-api.de/api/interpreter',
      'https://overpass.kumi.systems/api/interpreter',
    ];

    for (final url in sunucular) {
      if (liste.isNotEmpty) break;
      try {
        final res = await http
            .post(Uri.parse(url), headers: headers, body: {'data': q})
            .timeout(const Duration(seconds: 11));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final els = (data['elements'] as List?) ?? [];
          for (final e in els) {
            if (e is! Map) continue;
            final tags = e['tags'] is Map ? e['tags'] as Map : const {};
            final ad = (tags['name'] ?? tags['name:tr'] ?? 'Cami').toString().trim();
            final lat = (e['lat'] ?? (e['center'] is Map ? e['center']['lat'] : null));
            final lng = (e['lon'] ?? (e['center'] is Map ? e['center']['lon'] : null));
            if (lat is num && lng is num) {
              final key = '${ad.toLowerCase()}_${lat.toStringAsFixed(3)}';
              if (gorulen.add(key)) {
                liste.add(_YakinCami(
                  ad,
                  _haversineM(s.lat, s.lng, lat.toDouble(), lng.toDouble()),
                  _yonBul(s.lat, s.lng, lat.toDouble(), lng.toDouble()),
                ));
              }
            }
          }
        }
      } catch (_) {}
    }

    // 2. Aşama (Yedek): Photon OSM hızlı arama
    if (liste.isEmpty) {
      try {
        final uri = Uri.parse(
          'https://photon.komoot.io/api/?q=cami&lat=${s.lat}&lon=${s.lng}&limit=15',
        );
        final res = await http.get(uri, headers: headers).timeout(const Duration(seconds: 8));
        if (res.statusCode == 200) {
          final data = jsonDecode(utf8.decode(res.bodyBytes)) as Map<String, dynamic>;
          final feats = (data['features'] as List?) ?? [];
          for (final f in feats) {
            if (f is! Map) continue;
            final props = f['properties'] is Map ? f['properties'] as Map : const {};
            final geom = f['geometry'] is Map ? f['geometry'] as Map : const {};
            final coords = geom['coordinates'] is List ? geom['coordinates'] as List : null;
            if (coords != null && coords.length >= 2 && coords[0] is num && coords[1] is num) {
              final lng = (coords[0] as num).toDouble();
              final lat = (coords[1] as num).toDouble();
              final mesafe = _haversineM(s.lat, s.lng, lat, lng);
              if (mesafe > 12000) continue;
              final ad = (props['name'] ?? 'Cami').toString().trim();
              final key = '${ad.toLowerCase()}_${lat.toStringAsFixed(3)}';
              if (gorulen.add(key)) {
                liste.add(_YakinCami(ad, mesafe, _yonBul(s.lat, s.lng, lat, lng)));
              }
            }
          }
        }
      } catch (_) {}
    }

    if (liste.isNotEmpty) {
      liste.sort((a, b) => a.mesafeM.compareTo(b.mesafeM));
      final sonuc = liste.take(15).toList();
      try {
        final prefs = await SharedPreferences.getInstance();
        await prefs.setString(
          'wear_camiler_$anahtar',
          jsonEncode(sonuc.map((c) => {'a': c.ad, 'm': c.mesafeM, 'y': c.yon}).toList()),
        );
      } catch (_) {}
      if (mounted) {
        setState(() {
          _yakinCamiler = sonuc;
          _camilerSonKonum = anahtar;
          _camilerYukleniyor = false;
          _camilerHata = null;
        });
      }
    } else if (mounted) {
      setState(() {
        _camilerYukleniyor = false;
        _camilerHata = 'Camiler alınamadı. İnternet bağlantısını kontrol edip tekrar deneyin.';
      });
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
      case 6:
        aktifIcerik = _camilerSayfasi();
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

  Widget _miniMenuButon(
    IconData ikon,
    String etiket,
    int hedefSekme, {
    bool vurgu = false,
    VoidCallback? ozelTikla,
  }) {
    return GestureDetector(
      onTap: ozelTikla ??
          () {
            HapticFeedback.selectionClick();
            setState(() {
              _sekme = hedefSekme;
              if (hedefSekme == 5) _secilenIl = null;
            });
            if (hedefSekme == 6) _yakinCamileriYukle();
          },
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 30,
            height: 30,
            decoration: BoxDecoration(
              shape: BoxShape.circle,
              color: vurgu
                  ? const Color(0xFFE5C158).withValues(alpha: 0.25)
                  : Colors.black.withValues(alpha: 0.56),
              border: Border.all(
                color: const Color(0xFFE5C158).withValues(alpha: vurgu ? 0.85 : 0.48),
                width: 1.0,
              ),
              boxShadow: [
                BoxShadow(
                  color: Colors.black.withValues(alpha: 0.45),
                  blurRadius: 4,
                ),
              ],
            ),
            child: Icon(
              ikon,
              size: 14,
              color: vurgu ? const Color(0xFFFDE68A) : const Color(0xFFE5C158),
            ),
          ),
          const SizedBox(height: 2),
          Text(
            etiket,
            style: const TextStyle(
              color: Colors.white,
              fontSize: 8.2,
              fontWeight: FontWeight.w600,
              shadows: [Shadow(color: Colors.black, blurRadius: 4)],
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _kadranDegistir() async {
    HapticFeedback.selectionClick();
    final yeni = (_kadranModeli + 1) % _kadranAdlari.length;
    setState(() => _kadranModeli = yeni);
    final prefs = await SharedPreferences.getInstance();
    await prefs.setInt('wear_kadran_modeli', yeni);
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
    final bgAsset = _kadranArkaPlanlar[_kadranModeli.clamp(0, _kadranArkaPlanlar.length - 1)];
    final isFoto = _kadranModeli == 1 || _kadranModeli == 2;

    return LayoutBuilder(
      builder: (context, constraints) {
        final cap = math.min(constraints.maxWidth, constraints.maxHeight);
        final guvenliBosluk = (cap * 0.105).clamp(15.0, 28.0);
        final icGenislik = (cap - guvenliBosluk * 2).clamp(130.0, 240.0);

        return Stack(
          fit: StackFit.expand,
          children: [
            // 1. Tam ekran mimari / İslami kadran arka plan görseli
            Image.asset(
              bgAsset,
              fit: BoxFit.cover,
              alignment: Alignment.center,
            ),
            // 2. Okunabilirlik için merkezde yumuşak radyal karartma
            DecoratedBox(
              decoration: BoxDecoration(
                gradient: RadialGradient(
                  center: Alignment.center,
                  radius: 0.85,
                  colors: isFoto
                      ? [
                          Colors.black.withValues(alpha: 0.62),
                          Colors.black.withValues(alpha: 0.42),
                          Colors.black.withValues(alpha: 0.72),
                        ]
                      : [
                          Colors.black.withValues(alpha: 0.36),
                          Colors.black.withValues(alpha: 0.18),
                          Colors.black.withValues(alpha: 0.48),
                        ],
                ),
              ),
            ),
            // 3. Altın vakit ilerleme halkası + içerik
            CustomPaint(
              painter: _HalkaPainter(oran: oran),
              child: Center(
                child: Padding(
                  padding: EdgeInsets.all(guvenliBosluk),
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: SizedBox(
                      width: icGenislik,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          // Şehir + Tema değiştirme üst satırı (yarı saydam cam tasarım)
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              GestureDetector(
                                onTap: () {
                                  HapticFeedback.selectionClick();
                                  setState(() {
                                    _secilenIl = null;
                                    _sekme = 5;
                                  });
                                },
                                child: Container(
                                  constraints: BoxConstraints(maxWidth: icGenislik * 0.66),
                                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2.5),
                                  decoration: BoxDecoration(
                                    color: Colors.black.withValues(alpha: 0.52),
                                    borderRadius: BorderRadius.circular(12),
                                    border: Border.all(
                                      color: const Color(0xFFE5C158).withValues(alpha: 0.45),
                                    ),
                                  ),
                                  child: Row(
                                    mainAxisSize: MainAxisSize.min,
                                    children: [
                                      const Icon(
                                        Icons.location_on_rounded,
                                        size: 10,
                                        color: Color(0xFFE5C158),
                                      ),
                                      const SizedBox(width: 2),
                                      Flexible(
                                        child: Text(
                                          s.ad,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: const TextStyle(
                                            color: Colors.white,
                                            fontSize: 9.8,
                                            fontWeight: FontWeight.w700,
                                          ),
                                        ),
                                      ),
                                      const Icon(
                                        Icons.keyboard_arrow_down_rounded,
                                        size: 11,
                                        color: Color(0xFFE5C158),
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                              const SizedBox(width: 4),
                              GestureDetector(
                                onTap: _kadranDegistir,
                                child: Container(
                                  padding: const EdgeInsets.all(4),
                                  decoration: BoxDecoration(
                                    shape: BoxShape.circle,
                                    color: Colors.black.withValues(alpha: 0.52),
                                    border: Border.all(
                                      color: const Color(0xFFE5C158).withValues(alpha: 0.55),
                                    ),
                                  ),
                                  child: const Icon(
                                    Icons.wallpaper_rounded,
                                    size: 11,
                                    color: Color(0xFFFDE68A),
                                  ),
                                ),
                              ),
                            ],
                          ),
                          const SizedBox(height: 5),
                          // Saat (Dijital veya Altın Analog) — dokununca tema değişir
                          GestureDetector(
                            onTap: _kadranDegistir,
                            child: _kadranModeli == 3
                                ? SizedBox(
                                    width: 60,
                                    height: 60,
                                    child: CustomPaint(
                                      painter: _AnalogSaatPainter(simdi: _simdi),
                                    ),
                                  )
                                : Text(
                                    DateFormat('HH:mm').format(_simdi),
                                    style: const TextStyle(
                                      fontSize: 34,
                                      fontWeight: FontWeight.w800,
                                      letterSpacing: 1.0,
                                      color: Colors.white,
                                      height: 1.0,
                                      shadows: [
                                        Shadow(color: Colors.black87, blurRadius: 10),
                                        Shadow(color: Color(0x66E5C158), blurRadius: 14),
                                      ],
                                    ),
                                  ),
                          ),
                          const SizedBox(height: 5),
                          // Sıradaki vakit cam kapsülü
                          Container(
                            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 3),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.58),
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(
                                color: const Color(0xFFE5C158).withValues(alpha: 0.6),
                              ),
                            ),
                            child: Text(
                              '$hedefAd • $h:$m:$sec',
                              maxLines: 1,
                              style: const TextStyle(
                                color: Color(0xFFFDE68A),
                                fontSize: 10.5,
                                fontWeight: FontWeight.w800,
                                letterSpacing: 0.3,
                              ),
                            ),
                          ),
                          const SizedBox(height: 8),
                          // 5 şık yuvarlak cam ikon — alt cami siluetini kapatmaz, asla taşmaz
                          Row(
                            mainAxisAlignment: MainAxisAlignment.center,
                            children: [
                              _miniMenuButon(Icons.schedule_rounded, 'Vakit', 1),
                              const SizedBox(width: 5),
                              _miniMenuButon(Icons.touch_app_rounded, 'Zikir', 2),
                              const SizedBox(width: 5),
                              _miniMenuButon(Icons.explore_rounded, 'Kıble', 3),
                              const SizedBox(width: 5),
                              _miniMenuButon(Icons.menu_book_rounded, 'Dua', 4),
                              const SizedBox(width: 5),
                              _miniMenuButon(Icons.mosque_rounded, 'Cami', 6),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _sehirSecSayfasi() {
    if (_secilenIl == null) {
      return ListView.builder(
        padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
        itemCount: _iller.length + 1,
        itemBuilder: (context, idx) {
          if (idx == 0) {
            return _ustGeriButonu('İl Seç (81 İl • 973 İlçe)');
          }
          final ilAdi = _iller[idx - 1];
          final aktifIl = _sehirler[_sehirIdx].il == ilAdi;
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _secilenIl = ilAdi);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: aktifIl ? const Color(0xFF0E4A3B) : const Color(0xFF0D1D18),
                borderRadius: BorderRadius.circular(14),
                border: aktifIl
                    ? Border.all(color: const Color(0xFFF0C75E), width: 1.2)
                    : null,
              ),
              child: Row(
                children: [
                  Expanded(
                    child: Text(
                      ilAdi,
                      style: TextStyle(
                        fontSize: 12.5,
                        fontWeight: aktifIl ? FontWeight.bold : FontWeight.w500,
                        color: aktifIl ? const Color(0xFFFFE082) : Colors.white,
                      ),
                    ),
                  ),
                  const Icon(Icons.chevron_right_rounded, size: 16, color: Color(0xFFF0C75E)),
                ],
              ),
            ),
          );
        },
      );
    }

    final ilceler = <int>[];
    for (int i = 0; i < _sehirler.length; i++) {
      if (_sehirler[i].il == _secilenIl) ilceler.add(i);
    }
    return ListView.builder(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
      itemCount: ilceler.length + 1,
      itemBuilder: (context, idx) {
        if (idx == 0) {
          return GestureDetector(
            onTap: () {
              HapticFeedback.selectionClick();
              setState(() => _secilenIl = null);
            },
            child: Container(
              margin: const EdgeInsets.only(bottom: 8),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6),
              decoration: BoxDecoration(
                color: const Color(0xFF102A22),
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: const Color(0xFFF0C75E).withValues(alpha: 0.5)),
              ),
              child: Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const Icon(Icons.arrow_back_rounded, size: 14, color: Color(0xFFF0C75E)),
                  const SizedBox(width: 4),
                  Flexible(
                    child: Text(
                      '$_secilenIl (${ilceler.length})',
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        color: Color(0xFFFFE082),
                        fontSize: 11.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          );
        }
        final i = ilceler[idx - 1];
        final sehir = _sehirler[i];
        final secili = i == _sehirIdx;
        final etiket = sehir.ad == _secilenIl ? '${sehir.ad} (Merkez)' : sehir.ad;
        return GestureDetector(
          onTap: () {
            HapticFeedback.mediumImpact();
            setState(() {
              _sehirIdx = i;
              _secilenIl = null;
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
                    etiket,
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

  Widget _camilerSayfasi() {
    final s = _sehirler[_sehirIdx];
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
      children: [
        _ustGeriButonu('Yakın Camiler'),
        Center(
          child: Text(
            s.gosterim,
            style: const TextStyle(color: Color(0xFF94A3B8), fontSize: 10.5),
          ),
        ),
        const SizedBox(height: 6),
        if (_camilerYukleniyor)
          const Padding(
            padding: EdgeInsets.all(20),
            child: Center(
              child: SizedBox(
                width: 22,
                height: 22,
                child: CircularProgressIndicator(strokeWidth: 2, color: Color(0xFFF0C75E)),
              ),
            ),
          )
        else if (_camilerHata != null)
          Column(
            children: [
              Text(
                _camilerHata!,
                textAlign: TextAlign.center,
                style: const TextStyle(color: Color(0xFFFCA5A5), fontSize: 11.5),
              ),
              const SizedBox(height: 6),
              GestureDetector(
                onTap: () => _yakinCamileriYukle(zorla: true),
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                  decoration: BoxDecoration(
                    color: const Color(0xFF0E4A3B),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: const Text('Tekrar Dene', style: TextStyle(fontSize: 11, color: Color(0xFFFFE082))),
                ),
              ),
            ],
          )
        else if (_yakinCamiler.isEmpty)
          const Padding(
            padding: EdgeInsets.all(14),
            child: Text(
              'Bu bölgede kayıtlı cami bulunamadı.',
              textAlign: TextAlign.center,
              style: TextStyle(color: Colors.white70, fontSize: 11.5),
            ),
          )
        else
          ..._yakinCamiler.map((c) {
            final mesafeStr = c.mesafeM >= 1000
                ? '${(c.mesafeM / 1000).toStringAsFixed(1)} km'
                : '${c.mesafeM.round()} m';
            return Container(
              margin: const EdgeInsets.only(bottom: 5),
              padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 7),
              decoration: BoxDecoration(
                color: const Color(0xFF0D1D18),
                borderRadius: BorderRadius.circular(13),
                border: Border.all(color: const Color(0xFFF0C75E).withValues(alpha: 0.25)),
              ),
              child: Row(
                children: [
                  const Icon(Icons.mosque_rounded, size: 15, color: Color(0xFFF0C75E)),
                  const SizedBox(width: 7),
                  Expanded(
                    child: Text(
                      c.ad,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(fontSize: 11.5, fontWeight: FontWeight.w600, color: Colors.white),
                    ),
                  ),
                  const SizedBox(width: 4),
                  Text(
                    '$mesafeStr • ${c.yon}',
                    style: const TextStyle(fontSize: 10, fontWeight: FontWeight.w700, color: Color(0xFF5EEAD4)),
                  ),
                ],
              ),
            );
          }),
      ],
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
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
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
      padding: const EdgeInsets.fromLTRB(20, 26, 20, 32),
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
