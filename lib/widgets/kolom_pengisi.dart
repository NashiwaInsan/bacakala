import 'dart:math' as math;

import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/rendering.dart';
import 'package:material_ui/material_ui.dart';

/// Kolom yang mengisi tinggi minimum dari parent dengan membagi sisa ruang
/// ke sela-sela antar-anak, bukan menumpuknya di bawah.
///
/// [jarakMin] dan [bobot] panjangnya `children.length + 1`: sela sebelum anak
/// pertama, sela di antara anak-anak, dan sela setelah anak terakhir.
/// Setiap sela = jarakMin + sisa × bobot / total bobot.
///
/// Kalau isi lebih tinggi dari tinggi minimum, semua sela memakai jarakMin
/// dan kolom ikut memanjang (parent yang bisa di-scroll menampungnya).
///
/// Dibuat sebagai pengganti `IntrinsicHeight` + `Spacer`: anak di-layout
/// sungguhan, jadi aman untuk `LayoutBuilder` dan baris rata baseline.
class KolomPengisi extends MultiChildRenderObjectWidget {
  final List<double> jarakMin;
  final List<int> bobot;

  const KolomPengisi({
    super.key,
    required this.jarakMin,
    required this.bobot,
    required super.children,
  });

  @override
  RenderKolomPengisi createRenderObject(BuildContext context) {
    assert(jarakMin.length == children.length + 1);
    assert(bobot.length == children.length + 1);
    return RenderKolomPengisi(jarakMin, bobot);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderKolomPengisi renderObject,
  ) {
    renderObject
      ..jarakMin = jarakMin
      ..bobot = bobot;
  }
}

class _DataKolom extends ContainerBoxParentData<RenderBox> {}

class RenderKolomPengisi extends RenderBox
    with
        ContainerRenderObjectMixin<RenderBox, _DataKolom>,
        RenderBoxContainerDefaultsMixin<RenderBox, _DataKolom> {
  RenderKolomPengisi(this._jarakMin, this._bobot);

  List<double> _jarakMin;
  set jarakMin(List<double> nilai) {
    if (listEquals(nilai, _jarakMin)) return;
    _jarakMin = nilai;
    markNeedsLayout();
  }

  List<int> _bobot;
  set bobot(List<int> nilai) {
    if (listEquals(nilai, _bobot)) return;
    _bobot = nilai;
    markNeedsLayout();
  }

  @override
  void setupParentData(RenderBox child) {
    if (child.parentData is! _DataKolom) child.parentData = _DataKolom();
  }

  /// Hitung sela-sela dari total tinggi anak dan tinggi minimum.
  List<double> _sela(double tinggiAnak, double tinggiMin) {
    final totalMin = _jarakMin.fold<double>(0, (a, b) => a + b);
    final totalBobot = _bobot.fold<int>(0, (a, b) => a + b);
    final sisa = (tinggiMin - tinggiAnak - totalMin).clamp(0.0, double.infinity);
    return [
      for (var i = 0; i < _jarakMin.length; i++)
        _jarakMin[i] + (totalBobot == 0 ? 0 : sisa * _bobot[i] / totalBobot),
    ];
  }

  @override
  void performLayout() {
    final lebar = constraints.maxWidth;
    final aturanAnak = BoxConstraints.tightFor(width: lebar);

    var tinggiAnak = 0.0;
    var anak = firstChild;
    while (anak != null) {
      anak.layout(aturanAnak, parentUsesSize: true);
      tinggiAnak += anak.size.height;
      anak = childAfter(anak);
    }

    final sela = _sela(tinggiAnak, constraints.minHeight);
    final totalMin = _jarakMin.fold<double>(0, (a, b) => a + b);
    var y = sela[0];
    var i = 1;
    anak = firstChild;
    while (anak != null) {
      (anak.parentData! as _DataKolom).offset = Offset(0, y);
      y += anak.size.height + sela[i];
      i++;
      anak = childAfter(anak);
    }

    // Tinggi dihitung langsung (bukan dari y) supaya tidak ada galat
    // pembulatan yang membuat kolom 0.0000001 px lebih tinggi dari layar.
    final tinggi = math.max(constraints.minHeight, tinggiAnak + totalMin);
    size = constraints.constrain(Size(lebar, tinggi));
  }

  @override
  double computeMinIntrinsicHeight(double width) => _tinggiIntrinsik(width);

  @override
  double computeMaxIntrinsicHeight(double width) => _tinggiIntrinsik(width);

  double _tinggiIntrinsik(double width) {
    var total = _jarakMin.fold<double>(0, (a, b) => a + b);
    var anak = firstChild;
    while (anak != null) {
      total += anak.getMaxIntrinsicHeight(width);
      anak = childAfter(anak);
    }
    return total;
  }

  @override
  void paint(PaintingContext context, Offset offset) =>
      defaultPaint(context, offset);

  @override
  bool hitTestChildren(BoxHitTestResult result, {required Offset position}) =>
      defaultHitTestChildren(result, position: position);
}
