import 'dart:math' as math;

import 'package:flutter/material.dart';

import '../database/db_helper.dart';
import '../models/product.dart';
import '../widgets/rupiah_formatter.dart';

class DashboardScreen extends StatelessWidget {
  const DashboardScreen({super.key});

  List<_SunburstCategory> _buildSunburstData(List<Product> products) {
    final grouped = <String, List<Product>>{};
    for (final product in products) {
      grouped.putIfAbsent(product.category, () => []).add(product);
    }

    return grouped.entries.map((entry) {
      final children = entry.value
          .map(
            (product) => _SunburstItem(
              label: product.name,
              value: product.stock > 0 ? product.stock.toDouble() : 1,
            ),
          )
          .toList();
      final total = children.fold<double>(0, (sum, item) => sum + item.value);

      return _SunburstCategory(
        label: entry.key,
        value: total,
        children: children,
      );
    }).toList();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Grafik & Statistik')),
      body: FutureBuilder<List<Product>>(
        future: DBHelper.instance.getAll(),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(child: CircularProgressIndicator());
          }

          if (snapshot.hasError) {
            return Center(
              child: Text('Gagal memuat statistik: ${snapshot.error}'),
            );
          }

          final products = snapshot.data ?? [];
          final totalItems = products.length;
          final totalStock = products.fold<int>(
            0,
            (sum, product) => sum + product.stock,
          );
          final totalValue = products.fold<int>(
            0,
            (sum, product) => sum + (product.price * product.stock),
          );
          final sunburstData = _buildSunburstData(products);

          return ListView(
            padding: const EdgeInsets.all(16),
            children: [
              Wrap(
                spacing: 12,
                runSpacing: 12,
                children: [
                  _StatCard(
                    label: 'Jenis Produk',
                    value: totalItems.toString(),
                  ),
                  _StatCard(label: 'Total Stok', value: totalStock.toString()),
                  _StatCard(
                    label: 'Nilai Stok',
                    value: RupiahFormatter.format(totalValue),
                  ),
                ],
              ),
              const SizedBox(height: 24),
              Text(
                'Sunburst Stok Produk',
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 12),
              if (sunburstData.isEmpty)
                const Text('Belum ada data produk')
              else
                Column(
                  children: [
                    SizedBox(
                      height: 320,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          CustomPaint(
                            size: const Size.square(300),
                            painter: _SunburstPainter(
                              data: sunburstData,
                              colors: _SunburstColors.palette,
                              backgroundColor: Theme.of(
                                context,
                              ).colorScheme.surfaceContainerHighest,
                            ),
                          ),
                          Column(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Text(
                                totalStock.toString(),
                                style: Theme.of(context).textTheme.titleLarge,
                              ),
                              Text(
                                'Total Stok',
                                style: Theme.of(context).textTheme.labelMedium,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 16),
                    _SunburstLegend(data: sunburstData),
                  ],
                ),
            ],
          );
        },
      ),
    );
  }
}

class _SunburstPainter extends CustomPainter {
  final List<_SunburstCategory> data;
  final List<Color> colors;
  final Color backgroundColor;

  const _SunburstPainter({
    required this.data,
    required this.colors,
    required this.backgroundColor,
  });

  @override
  void paint(Canvas canvas, Size size) {
    final total = data.fold<double>(0, (sum, category) => sum + category.value);
    if (total <= 0) return;

    final center = Offset(size.width / 2, size.height / 2);
    final radius = math.min(size.width, size.height) / 2;
    final gap = radius * 0.018;
    final innerRadius = radius * 0.26;
    final categoryOuterRadius = radius * 0.58;
    final productOuterRadius = radius * 0.95;
    final categoryWidth = categoryOuterRadius - innerRadius - gap;
    final productWidth = productOuterRadius - categoryOuterRadius - gap;
    var startAngle = -math.pi / 2;

    final backgroundPaint = Paint()
      ..color = backgroundColor
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.butt;

    backgroundPaint.strokeWidth = categoryWidth;
    canvas.drawCircle(center, innerRadius + categoryWidth / 2, backgroundPaint);

    backgroundPaint.strokeWidth = productWidth;
    canvas.drawCircle(
      center,
      categoryOuterRadius + gap + productWidth / 2,
      backgroundPaint,
    );

    for (var categoryIndex = 0; categoryIndex < data.length; categoryIndex++) {
      final category = data[categoryIndex];
      final categorySweep = (category.value / total) * math.pi * 2;
      final baseColor = colors[categoryIndex % colors.length];

      _drawArc(
        canvas: canvas,
        center: center,
        radius: innerRadius + categoryWidth / 2,
        strokeWidth: categoryWidth,
        startAngle: startAngle,
        sweepAngle: categorySweep,
        color: baseColor,
      );

      var productStartAngle = startAngle;
      for (
        var itemIndex = 0;
        itemIndex < category.children.length;
        itemIndex++
      ) {
        final item = category.children[itemIndex];
        final itemSweep = category.value == 0
            ? 0.0
            : (item.value / category.value) * categorySweep;
        final itemColor = Color.lerp(
          baseColor,
          Colors.white,
          0.16 + (itemIndex % 3) * 0.12,
        )!;

        _drawArc(
          canvas: canvas,
          center: center,
          radius: categoryOuterRadius + gap + productWidth / 2,
          strokeWidth: productWidth,
          startAngle: productStartAngle,
          sweepAngle: itemSweep,
          color: itemColor,
        );

        productStartAngle += itemSweep;
      }

      startAngle += categorySweep;
    }
  }

  void _drawArc({
    required Canvas canvas,
    required Offset center,
    required double radius,
    required double strokeWidth,
    required double startAngle,
    required double sweepAngle,
    required Color color,
  }) {
    if (sweepAngle <= 0) return;

    final paint = Paint()
      ..color = color
      ..style = PaintingStyle.stroke
      ..strokeWidth = strokeWidth
      ..strokeCap = StrokeCap.butt;
    final rect = Rect.fromCircle(center: center, radius: radius);
    canvas.drawArc(rect, startAngle, sweepAngle, false, paint);
  }

  @override
  bool shouldRepaint(covariant _SunburstPainter oldDelegate) {
    return oldDelegate.data != data ||
        oldDelegate.colors != colors ||
        oldDelegate.backgroundColor != backgroundColor;
  }
}

class _SunburstLegend extends StatelessWidget {
  final List<_SunburstCategory> data;

  const _SunburstLegend({required this.data});

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        for (
          var categoryIndex = 0;
          categoryIndex < data.length;
          categoryIndex++
        )
          Padding(
            padding: const EdgeInsets.only(bottom: 12),
            child: _LegendCategory(
              category: data[categoryIndex],
              color: _SunburstColors
                  .palette[categoryIndex % _SunburstColors.palette.length],
            ),
          ),
      ],
    );
  }
}

class _LegendCategory extends StatelessWidget {
  final _SunburstCategory category;
  final Color color;

  const _LegendCategory({required this.category, required this.color});

  @override
  Widget build(BuildContext context) {
    final stock = category.value.round();

    return Card(
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 12,
                  height: 12,
                  decoration: BoxDecoration(
                    color: color,
                    shape: BoxShape.circle,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    category.label,
                    style: Theme.of(context).textTheme.titleSmall,
                  ),
                ),
                Text('$stock stok'),
              ],
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final item in category.children)
                  Chip(
                    label: Text('${item.label}: ${item.value.round()}'),
                    visualDensity: VisualDensity.compact,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _StatCard extends StatelessWidget {
  final String label;
  final String value;

  const _StatCard({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    return SizedBox(
      width: 180,
      child: Card(
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label, style: Theme.of(context).textTheme.labelLarge),
              const SizedBox(height: 8),
              Text(value, style: Theme.of(context).textTheme.titleLarge),
            ],
          ),
        ),
      ),
    );
  }
}

class _SunburstCategory {
  final String label;
  final double value;
  final List<_SunburstItem> children;

  const _SunburstCategory({
    required this.label,
    required this.value,
    required this.children,
  });
}

class _SunburstItem {
  final String label;
  final double value;

  const _SunburstItem({required this.label, required this.value});
}

class _SunburstColors {
  static const palette = [
    Color(0xFF009688),
    Color(0xFF3F51B5),
    Color(0xFFFF9800),
    Color(0xFFE91E63),
    Color(0xFF607D8B),
    Color(0xFF8BC34A),
  ];
}
