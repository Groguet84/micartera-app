import 'package:flutter_test/flutter_test.dart';
import 'package:micartera/core/formato.dart';

void main() {
  test('importes en español sin perder céntimos', () {
    expect(euros('1234.5'), '1.234,50 €');
    expect(euros('1234567.89'), '1.234.567,89 €');
    expect(euros('0.10'), '0,10 €');
    expect(euros('-50.00'), '-50,00 €');
    expect(euros('12.00', signo: true), '+12,00 €');
    expect(euros('0.00', signo: true), '0,00 €');
    expect(euros('-0.00'), '0,00 €');
    expect(euros('999.995'), '1.000,00 €');
    expect(euros('99999999999.99'), '99.999.999.999,99 €');
  });

  test('números con sus decimales', () {
    expect(numero('0.000012', decimales: null), '0,000012');
    expect(numero('42.86', signo: true), '+42,86');
  });

  test('meses', () {
    expect(nombreMes(DateTime(2026, 3)), 'marzo de 2026');
    expect(mesApi(DateTime(2026, 3)), '2026-03');
    expect(fechaApi(DateTime(2026, 3, 5)), '2026-03-05');
  });

  test('leer lo que escribe el usuario', () {
    expect(leerImporte('1234,5'), '1234.5');
    expect(leerImporte('1.234,56'), '1234.56');
    expect(leerImporte('1234.56'), '1234.56');
    expect(leerImporte('1.234'), '1234');
    expect(leerImporte(' 12 € '), '12');
    expect(leerImporte('-20'), '-20');
    expect(leerImporte('-0'), '0');
    expect(leerImporte('1,234'), isNull);
    expect(leerImporte('abc'), isNull);
    expect(leerImporte(''), isNull);
    expect(leerImporte('0,00012', decimales: 12), '0.00012');
  });

  test('sumar importes exactos', () {
    expect(sumarImportes(['0.10', '0.20']), '0.30');
    expect(sumarImportes(['1500.10', '-0.20']), '1499.90');
    expect(sumarImportes(['-5', '1.5']), '-3.50');
    expect(sumarImportes([]), '0.00');
  });
}
