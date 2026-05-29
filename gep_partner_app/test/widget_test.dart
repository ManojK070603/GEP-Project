import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:gep_partner_app/app/app.dart';

void main() {
  testWidgets('App loads with navigation bar', (tester) async {
    await tester.pumpWidget(const GEPPartnerApp());
    expect(find.byType(NavigationBar), findsOneWidget);
  });
}
