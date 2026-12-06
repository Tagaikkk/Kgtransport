import 'package:flutter_map/flutter_map.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:latlong2/latlong.dart' hide Path;
import 'package:material_ui/material_ui.dart';

import '../../features/geo/data/geo_repository_impl.dart';
import '../../l10n/app_localizations.dart';
import '../models/market.dart';
import '../providers.dart';
import 'kit.dart';
import 'theme.dart';

LatLng toLatLng(GeoPoint p) => LatLng(p.lat, p.lng);
GeoPoint toGeo(LatLng p) => GeoPoint(p.latitude, p.longitude);

/// Карта приложения: тайлы из конфигурации или «схема» без сети (веб-демо).
class AppMap extends ConsumerWidget {
  const AppMap({super.key, required this.center, this.zoom = 12, this.layers = const [], this.controller, this.onTap, this.onMoved});

  final GeoPoint center;
  final double zoom;
  final List<Widget> layers;
  final MapController? controller;
  final void Function(GeoPoint)? onTap;
  final void Function(GeoPoint center)? onMoved;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final tiles = ref.watch(appConfigProvider).mapTilesUrl;
    return FlutterMap(
      mapController: controller,
      options: MapOptions(
        initialCenter: toLatLng(center),
        initialZoom: zoom,
        minZoom: 5,
        maxZoom: 18,
        backgroundColor: const Color(0xFFEFEADF),
        interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        onTap: onTap == null ? null : (_, p) => onTap!(toGeo(p)),
        onMapEvent: onMoved == null
            ? null
            : (e) {
                if (e is MapEventMoveEnd || e is MapEventFlingAnimationEnd || e is MapEventDoubleTapZoomEnd || e is MapEventScrollWheelZoom) {
                  onMoved!(toGeo(e.camera.center));
                }
              },
      ),
      children: [
        if (tiles.isEmpty)
          const _SchematicLayer()
        else
          TileLayer(urlTemplate: tiles, userAgentPackageName: 'kg.transport.app', maxNativeZoom: 19),
        ...layers,
        if (tiles.isNotEmpty)
          const Align(
            alignment: Alignment.bottomLeft,
            child: Padding(
              padding: EdgeInsets.all(4),
              child: Text('© OpenStreetMap', style: TextStyle(fontSize: 10, color: AppColors.ink2)),
            ),
          ),
      ],
    );
  }
}

/// Подложка без тайлов: координатная сетка и крупные города — чтобы демо работало офлайн.
class _SchematicLayer extends StatelessWidget {
  const _SchematicLayer();

  static const _cities = [
    ('Бишкек', GeoPoint(42.8746, 74.6122)),
    ('Токмок', GeoPoint(42.8421, 75.3015)),
    ('Кант', GeoPoint(42.8910, 74.8508)),
    ('Кара-Балта', GeoPoint(42.8143, 73.8486)),
    ('Чолпон-Ата', GeoPoint(42.6491, 77.0828)),
    ('Каракол', GeoPoint(42.4907, 78.3936)),
    ('Нарын', GeoPoint(41.4287, 75.9911)),
    ('Ош', GeoPoint(40.5283, 72.7985)),
    ('Жалал-Абад', GeoPoint(40.9333, 73.0000)),
    ('Талас', GeoPoint(42.5228, 72.2427)),
    ('Баткен', GeoPoint(40.0626, 70.8194)),
  ];

  @override
  Widget build(BuildContext context) {
    final camera = MapCamera.of(context);
    return Stack(children: [
      Positioned.fill(child: CustomPaint(painter: _GridPainter(camera))),
      MarkerLayer(markers: [
        for (final (name, p) in _cities)
          Marker(
            point: toLatLng(p),
            width: 120,
            height: 24,
            child: Center(
              child: Text(name, style: const TextStyle(color: Color(0xFF9A927F), fontWeight: FontWeight.w700, fontSize: 12)),
            ),
          ),
      ]),
    ]);
  }
}

class _GridPainter extends CustomPainter {
  _GridPainter(this.camera);

  final MapCamera camera;

  @override
  void paint(Canvas canvas, Size size) {
    final minor = Paint()
      ..color = const Color(0xFFE2DBCB)
      ..strokeWidth = 1;
    // шаг сетки подбираем под масштаб: ~60–120 px между линиями
    final bounds = camera.visibleBounds;
    var step = 1.0;
    while (step > 0.0005 && (camera.getOffsetFromOrigin(LatLng(0, step)).dx - camera.getOffsetFromOrigin(const LatLng(0, 0)).dx).abs() > 140) {
      step /= 2;
    }
    final startLng = (bounds.west / step).floor() * step;
    for (var lng = startLng; lng <= bounds.east; lng += step) {
      final x = camera.getOffsetFromOrigin(LatLng(bounds.north, lng)).dx;
      canvas.drawLine(Offset(x, 0), Offset(x, size.height), minor);
    }
    final startLat = (bounds.south / step).floor() * step;
    for (var lat = startLat; lat <= bounds.north; lat += step) {
      final y = camera.getOffsetFromOrigin(LatLng(lat, bounds.west)).dy;
      canvas.drawLine(Offset(0, y), Offset(size.width, y), minor);
    }
  }

  @override
  bool shouldRepaint(_GridPainter old) => old.camera != camera;
}

/// Метка на карте: цветной «пузырь» с иконкой.
Marker pinMarker(GeoPoint p, {required Color color, required IconData icon, Color iconColor = Colors.white, VoidCallback? onTap, Key? key, double size = 44}) =>
    Marker(
      key: key,
      point: toLatLng(p),
      width: size,
      height: size + 10,
      alignment: Alignment.topCenter,
      child: GestureDetector(
        onTap: onTap,
        child: Column(children: [
          Container(
            width: size,
            height: size,
            decoration: BoxDecoration(
              color: color,
              shape: BoxShape.circle,
              border: Border.all(color: Colors.white, width: 3),
              boxShadow: const [BoxShadow(color: Color(0x33000000), blurRadius: 8, offset: Offset(0, 3))],
            ),
            child: Icon(icon, color: iconColor, size: size * 0.5),
          ),
          CustomPaint(size: const Size(12, 8), painter: _TailPainter(color)),
        ]),
      ),
    );

class _TailPainter extends CustomPainter {
  const _TailPainter(this.color);

  final Color color;

  @override
  void paint(Canvas canvas, Size size) => canvas.drawPath(
        Path()
          ..moveTo(0, 0)
          ..lineTo(size.width, 0)
          ..lineTo(size.width / 2, size.height)
          ..close(),
        Paint()..color = color,
      );

  @override
  bool shouldRepaint(_TailPainter old) => old.color != color;
}

/// Выбор точки: двигаете карту под булавку и пишете адрес (ориентир для водителя).
class PlacePickerPage extends ConsumerStatefulWidget {
  const PlacePickerPage({super.key, required this.title, this.initial});

  final String title;
  final Place? initial;

  @override
  ConsumerState<PlacePickerPage> createState() => _PlacePickerPageState();
}

class _PlacePickerPageState extends ConsumerState<PlacePickerPage> {
  final _map = MapController();
  late final _address = TextEditingController(text: widget.initial?.address);
  late GeoPoint _center = widget.initial?.point ?? GeoPoint.bishkek;
  bool _locating = false;

  @override
  void dispose() {
    _address.dispose();
    super.dispose();
  }

  Future<void> _locate() async {
    setState(() => _locating = true);
    final p = await ref.read(locationServiceProvider).current();
    if (!mounted) return;
    setState(() => _locating = false);
    if (p == null) {
      showToast(context, AppLocalizations.of(context).locationUnavailable);
      return;
    }
    _center = p;
    _map.move(toLatLng(p), 16);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context);
    final ok = _address.text.trim().length >= 3;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: Column(children: [
        Expanded(
          child: Stack(children: [
            AppMap(controller: _map, center: _center, zoom: widget.initial == null ? 12 : 16, onMoved: (c) => _center = c),
            const IgnorePointer(
              child: Center(
                child: Padding(
                  padding: EdgeInsets.only(bottom: 46),
                  child: Icon(Icons.location_pin, size: 52, color: AppColors.red, shadows: [Shadow(blurRadius: 8, color: Color(0x55000000))]),
                ),
              ),
            ),
            Positioned(
              right: 16,
              bottom: 16,
              child: FloatingActionButton.small(
                heroTag: 'locate',
                backgroundColor: Colors.white,
                onPressed: _locating ? null : _locate,
                child: _locating ? const SizedBox.square(dimension: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.my_location, color: AppColors.ink),
              ),
            ),
          ]),
        ),
        Material(
          color: AppColors.sand,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(16, 14, 16, 12),
              child: Column(mainAxisSize: MainAxisSize.min, crossAxisAlignment: CrossAxisAlignment.stretch, children: [
                Text(l.pickPlaceHint, style: const TextStyle(color: AppColors.ink2)),
                const SizedBox(height: 10),
                TextField(
                  key: const Key('placeAddress'),
                  controller: _address,
                  onChanged: (_) => setState(() {}),
                  decoration: InputDecoration(labelText: l.address, hintText: l.addressHint, prefixIcon: const Icon(Icons.place_outlined)),
                ),
                const SizedBox(height: 12),
                FilledButton(
                  key: const Key('placeDone'),
                  onPressed: ok ? () => Navigator.pop(context, Place(point: _center, address: _address.text.trim())) : null,
                  child: Text(l.done),
                ),
              ]),
            ),
          ),
        ),
      ]),
    );
  }
}

Future<Place?> pickPlace(BuildContext context, {required String title, Place? initial}) =>
    Navigator.of(context).push<Place>(MaterialPageRoute(builder: (_) => PlacePickerPage(title: title, initial: initial)));

/// Поле-кнопка «Откуда / Куда / Адрес»: показывает выбранное и открывает выбор.
class PickerField extends StatelessWidget {
  const PickerField({super.key, required this.label, required this.value, required this.icon, required this.onTap, this.iconColor = AppColors.red});

  final String label;
  final String? value;
  final IconData icon;
  final VoidCallback onTap;
  final Color iconColor;

  @override
  Widget build(BuildContext context) => AppCard(
        onTap: onTap,
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(children: [
          Icon(icon, color: iconColor),
          const SizedBox(width: 12),
          Expanded(
            child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text(label, style: const TextStyle(color: AppColors.ink3, fontSize: 12.5)),
              const SizedBox(height: 2),
              Text(value ?? '—',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(fontSize: 16, fontWeight: FontWeight.w700, color: value == null ? AppColors.ink3 : AppColors.ink)),
            ]),
          ),
          const Icon(Icons.chevron_right, color: AppColors.ink3),
        ]),
      );
}
