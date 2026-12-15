import 'package:flutter/material.dart';
import 'package:flutter_map/flutter_map.dart';
import 'package:latlong2/latlong.dart';

import '../../core/config/app_config.dart';
import '../../core/theme/app_theme.dart';

class MapPreview extends StatelessWidget {
  const MapPreview({
    super.key,
    required this.position,
    this.height = 120,
    this.onTap,
  });

  final LatLng position;
  final double height;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    return Container(
      height: height,
      clipBehavior: Clip.antiAlias,
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(10),
        border: Border.all(color: AppColors.line),
      ),
      child: Stack(
        fit: StackFit.expand,
        children: [
          IgnorePointer(
            child: FlutterMap(
              options: MapOptions(
                initialCenter: position,
                initialZoom: 15,
                interactionOptions: const InteractionOptions(flags: InteractiveFlag.none),
              ),
              children: [
                TileLayer(
                  urlTemplate: AppConfig.tileUrl,
                  userAgentPackageName: AppConfig.packageName,
                ),
                MarkerLayer(
                  markers: [
                    Marker(
                      point: position,
                      width: 32,
                      height: 32,
                      child: const Icon(Icons.location_on_rounded, color: AppColors.teal, size: 32),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (onTap != null)
            Material(
              color: Colors.transparent,
              child: InkWell(onTap: onTap),
            ),
        ],
      ),
    );
  }
}
