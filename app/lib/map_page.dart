/// The entries of a list on a map.
library;

import 'dart:math';

import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';
import 'package:material_ui/material_ui.dart';

import 'spots.dart';
import 'texts.dart';
import 'ui.dart';

/// What the map needs to know about an entry.
typedef Pin = ({Located item, IconData icon, Color color, void Function(BuildContext) open});

/// The light map turned dark: brightness reversed, colours kept faint so that the pins stand out.
Widget _dark(BuildContext context, Widget tile, TileImage image) => ColorFiltered(colorFilter: _night, child: tile);

const _night = ColorFilter.matrix(<double>[
  0.054, -0.823, -0.083, 0, 236, //
  -0.246, -0.523, -0.083, 0, 240,
  -0.246, -0.823, 0.217, 0, 250,
  0, 0, 0, 1, 0,
]);

class MapPage extends StatefulWidget {
  const MapPage({super.key, required this.title, required this.pins, required this.spot, required this.radius});

  final String title;
  final List<Pin> pins;
  final Spot? spot;
  final int radius;

  @override
  State<MapPage> createState() => _MapPageState();
}

class _MapPageState extends State<MapPage> {
  final _map = MapController();

  /// Pins closer together than this many pixels become one.
  static const _cell = 54.0;

  @override
  void dispose() {
    _map.dispose();
    super.dispose();
  }

  List<Marker> _markers(MapCamera camera) {
    final groups = <(int, int), List<Pin>>{};
    final seen = camera.visibleBounds;
    for (final pin in widget.pins) {
      final at = LatLng(pin.item.lat, pin.item.lon);
      if (!seen.contains(at)) continue;
      final p = camera.projectAtZoom(at);
      groups.putIfAbsent(((p.dx / _cell).floor(), (p.dy / _cell).floor()), () => []).add(pin);
    }
    return [for (final group in groups.values) group.length == 1 ? _single(group.first) : _several(group, camera)];
  }

  Marker _single(Pin pin) => Marker(
    point: LatLng(pin.item.lat, pin.item.lon),
    width: 40,
    height: 40,
    child: Semantics(
      button: true,
      label: pin.item.name,
      child: GestureDetector(
        onTap: () => pin.open(context),
        child: DecoratedBox(
          decoration: BoxDecoration(color: pin.color, shape: BoxShape.circle, border: Border.all(color: Palette.background, width: 2)),
          child: Icon(pin.icon, size: 20, color: Palette.background),
        ),
      ),
    ),
  );

  Marker _several(List<Pin> group, MapCamera camera) {
    final lat = group.fold(0.0, (s, p) => s + p.item.lat) / group.length, lon = group.fold(0.0, (s, p) => s + p.item.lon) / group.length;
    // Entries at one and the same place cannot be told apart by zooming in.
    final together = camera.zoom >= 17.5 || group.every((p) => (p.item.lat - lat).abs() < 0.0002 && (p.item.lon - lon).abs() < 0.0002);
    return Marker(
      point: LatLng(lat, lon),
      width: 46,
      height: 46,
      child: Semantics(
        button: true,
        label: Texts.of(context)('${group.length} Einträge', '${group.length} entries'),
        child: GestureDetector(
          onTap: () => together ? _list(group) : _map.move(LatLng(lat, lon), min(camera.zoom + 2, 18)),
          child: Container(
            alignment: Alignment.center,
            decoration: BoxDecoration(color: Palette.raised, shape: BoxShape.circle, border: Border.all(color: Palette.accent, width: 2)),
            child: Text('${group.length}', style: const TextStyle(fontWeight: FontWeight.w700, fontSize: 14)),
          ),
        ),
      ),
    );
  }

  void _list(List<Pin> group) => showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (sheet) => ConstrainedBox(
      constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(sheet).height * 0.7),
      child: ListView(
        shrinkWrap: true,
        padding: const EdgeInsets.fromLTRB(8, 0, 8, 16),
        children: [
          for (final pin in group)
            ListTile(
              leading: IconPatch(pin.icon, pin.color, size: 38),
              title: Text(pin.item.name, maxLines: 2, overflow: TextOverflow.ellipsis),
              onTap: () {
                Navigator.pop(sheet);
                pin.open(context);
              },
            ),
        ],
      ),
    ),
  );

  @override
  Widget build(BuildContext context) {
    final spot = widget.spot;
    final center = spot == null ? const LatLng(50, 10) : LatLng(spot.lat, spot.lon);
    // The whole circle fits on a phone at this zoom.
    final zoom = spot == null ? 3.6 : 14.2 - log(widget.radius) / ln2;
    return Scaffold(
      appBar: AppBar(title: Text(widget.title)),
      body: FlutterMap(
        mapController: _map,
        options: MapOptions(
          initialCenter: center,
          initialZoom: zoom,
          minZoom: 3,
          maxZoom: 18.5,
          backgroundColor: Palette.surface,
          interactionOptions: const InteractionOptions(flags: InteractiveFlag.all & ~InteractiveFlag.rotate),
        ),
        children: [
          TileLayer(urlTemplate: 'https://tile.openstreetmap.org/{z}/{x}/{y}.png', userAgentPackageName: 'io.github.kungfubrot.homesweethome', maxNativeZoom: 19, tileBuilder: _dark),
          if (spot != null)
            CircleLayer(
              circles: [
                CircleMarker(point: center, radius: widget.radius * 1000, useRadiusInMeter: true, color: Colors.transparent, borderColor: Palette.accent.withValues(alpha: 0.5), borderStrokeWidth: 1.5),
                CircleMarker(point: center, radius: 7, color: Palette.accent, borderColor: Palette.background, borderStrokeWidth: 2),
              ],
            ),
          Builder(builder: (context) => MarkerLayer(markers: _markers(MapCamera.of(context)))),
          SafeArea(
            child: Align(
              alignment: Alignment.bottomRight,
              child: GestureDetector(
                onTap: () => openLink(context, 'https://www.openstreetmap.org/copyright'),
                child: Container(
                  margin: const EdgeInsets.all(8),
                  padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                  decoration: BoxDecoration(color: Palette.background.withValues(alpha: 0.75), borderRadius: BorderRadius.circular(6)),
                  child: Text(Texts.of(context)('© OpenStreetMap-Mitwirkende', '© OpenStreetMap contributors'), style: const TextStyle(fontSize: 11.5, color: Palette.muted)),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}
