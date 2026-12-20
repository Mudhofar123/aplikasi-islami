import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Dzikir {
  final String nama;
  final String arab;
  final String latin;

  const _Dzikir(this.nama, this.arab, this.latin);
}

const List<_Dzikir> _daftarDzikir = [
  _Dzikir('Subhanallah', 'سُبْحَانَ اللّٰهِ', 'Subhanallah'),
  _Dzikir('Alhamdulillah', 'اَلْحَمْدُ لِلّٰهِ', 'Alhamdulillah'),
  _Dzikir('Allahu Akbar', 'اَللّٰهُ أَكْبَرُ', 'Allahu Akbar'),
  _Dzikir('Tahlil', 'لَا إِلٰهَ إِلَّا اللّٰهُ', 'La ilaha illallah'),
  _Dzikir('Istighfar', 'أَسْتَغْفِرُ اللّٰهَ', 'Astaghfirullah'),
  _Dzikir(
    'Hauqalah',
    'لَا حَوْلَ وَلَا قُوَّةَ إِلَّا بِاللّٰهِ',
    'La haula wa la quwwata illa billah',
  ),
  _Dzikir(
    'Shalawat',
    'اَللّٰهُمَّ صَلِّ عَلٰى سَيِّدِنَا مُحَمَّدٍ',
    'Allahumma shalli ala sayyidina Muhammad',
  ),
  _Dzikir('Bebas', '', 'Hitung bebas'),
];

const List<int> _pilihanTarget = [33, 99, 100, 0];

/// Tasbih digital: ketuk lingkaran untuk menambah hitungan.
class TasbihPage extends StatefulWidget {
  const TasbihPage({super.key});

  @override
  State<TasbihPage> createState() => _TasbihPageState();
}

class _TasbihPageState extends State<TasbihPage> {
  int _dzikir = 0;
  int _target = 33;
  int _hitung = 0;
  int _putaran = 0;
  bool _getar = true;

  @override
  void initState() {
    super.initState();
    _muat();
  }

  Future<void> _muat() async {
    try {
      final p = await SharedPreferences.getInstance();
      var d = p.getInt('tasbih_dzikir') ?? 0;
      if (d < 0 || d >= _daftarDzikir.length) {
        d = 0;
      }
      var t = p.getInt('tasbih_target') ?? 33;
      if (!_pilihanTarget.contains(t)) {
        t = 33;
      }
      if (!mounted) {
        return;
      }
      setState(() {
        _dzikir = d;
        _target = t;
        _hitung = p.getInt('tasbih_hitung') ?? 0;
        _putaran = p.getInt('tasbih_putaran') ?? 0;
        _getar = p.getBool('tasbih_getar') ?? true;
      });
    } catch (_) {}
  }

  Future<void> _simpan() async {
    try {
      final p = await SharedPreferences.getInstance();
      await p.setInt('tasbih_dzikir', _dzikir);
      await p.setInt('tasbih_target', _target);
      await p.setInt('tasbih_hitung', _hitung);
      await p.setInt('tasbih_putaran', _putaran);
      await p.setBool('tasbih_getar', _getar);
    } catch (_) {}
  }

  void _ketuk() {
    setState(() {
      if (_target > 0 && _hitung >= _target) {
        _hitung = 0;
      }
      _hitung++;
    });
    if (_target > 0 && _hitung == _target) {
      _putaran++;
      if (_getar) {
        HapticFeedback.heavyImpact();
      }
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Target $_target tercapai. Putaran ke-$_putaran.'),
          duration: const Duration(seconds: 2),
        ),
      );
    } else if (_getar) {
      HapticFeedback.lightImpact();
    }
    _simpan();
  }

  void _ulang() {
    setState(() {
      _hitung = 0;
      _putaran = 0;
    });
    _simpan();
  }

  void _gantiDzikir(int i) {
    setState(() {
      _dzikir = i;
      _hitung = 0;
      _putaran = 0;
    });
    _simpan();
  }

  void _gantiTarget(int t) {
    setState(() {
      _target = t;
      _hitung = 0;
      _putaran = 0;
    });
    _simpan();
  }

  @override
  Widget build(BuildContext context) {
    final tema = Theme.of(context);
    final d = _daftarDzikir[_dzikir];
    final progres = _target > 0 ? _hitung / _target : 0.0;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Tasbih Digital'),
        actions: [
          IconButton(
            tooltip: _getar ? 'Getar aktif' : 'Getar mati',
            icon: Icon(_getar ? Icons.vibration : Icons.phone_android),
            onPressed: () {
              setState(() => _getar = !_getar);
              _simpan();
            },
          ),
          IconButton(
            tooltip: 'Ulang dari nol',
            icon: const Icon(Icons.refresh),
            onPressed: _ulang,
          ),
        ],
      ),
      body: SafeArea(
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            SizedBox(
              height: 44,
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: _daftarDzikir.length,
                separatorBuilder: (_, __) => const SizedBox(width: 8),
                itemBuilder: (context, i) {
                  return ChoiceChip(
                    label: Text(_daftarDzikir[i].nama),
                    selected: _dzikir == i,
                    onSelected: (_) => _gantiDzikir(i),
                  );
                },
              ),
            ),
            const SizedBox(height: 16),
            if (d.arab.isNotEmpty)
              Text(
                d.arab,
                textAlign: TextAlign.center,
                textDirection: TextDirection.rtl,
                style: const TextStyle(
                  fontFamily: 'Amiri',
                  fontSize: 34,
                  height: 1.8,
                ),
              ),
            Text(
              d.latin,
              textAlign: TextAlign.center,
              style: tema.textTheme.bodyLarge?.copyWith(
                fontStyle: FontStyle.italic,
              ),
            ),
            const SizedBox(height: 20),
            Center(
              child: GestureDetector(
                onTap: _ketuk,
                child: SizedBox(
                  width: 260,
                  height: 260,
                  child: Stack(
                    alignment: Alignment.center,
                    children: [
                      SizedBox(
                        width: 260,
                        height: 260,
                        child: CircularProgressIndicator(
                          value: _target > 0 ? progres : 0,
                          strokeWidth: 10,
                          backgroundColor:
                              tema.colorScheme.surfaceContainerHighest,
                        ),
                      ),
                      Container(
                        width: 220,
                        height: 220,
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: tema.colorScheme.primaryContainer,
                        ),
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              '$_hitung',
                              style: TextStyle(
                                fontSize: 72,
                                fontWeight: FontWeight.bold,
                                color: tema.colorScheme.onPrimaryContainer,
                              ),
                            ),
                            Text(
                              _target > 0 ? 'dari $_target' : 'tanpa target',
                              style: tema.textTheme.bodyMedium?.copyWith(
                                color: tema.colorScheme.onPrimaryContainer,
                              ),
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Ketuk lingkaran untuk menghitung',
                style: tema.textTheme.bodySmall,
              ),
            ),
            const SizedBox(height: 16),
            Center(
              child: Text(
                'Putaran selesai: $_putaran',
                style: tema.textTheme.titleMedium,
              ),
            ),
            const SizedBox(height: 16),
            Text('Target hitungan', style: tema.textTheme.labelLarge),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              children: [
                for (final t in _pilihanTarget)
                  ChoiceChip(
                    label: Text(t == 0 ? 'Tanpa target' : '$t'),
                    selected: _target == t,
                    onSelected: (_) => _gantiTarget(t),
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
