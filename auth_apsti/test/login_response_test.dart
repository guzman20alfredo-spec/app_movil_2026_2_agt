import 'dart:convert';
import 'package:flutter_test/flutter_test.dart';
import 'package:auth_apsti/models/login_response.dart';
import 'package:auth_apsti/models/product.dart';

void main() {
  test('LoginResponse.fromJson lee los campos del JSON', () {
    const raw = '{"id":1,"username":"emilys","email":"e@x.com",'
        '"firstName":"Emily","lastName":"Johnson",'
        '"accessToken":"a.b.c","refreshToken":"d.e.f"}';

    final r = LoginResponse.fromJson(jsonDecode(raw) as Map<String, dynamic>);

    expect(r.id, 1);
    expect(r.firstName, 'Emily');
    expect(r.image, isNull);
    expect(r.toJson()['username'], 'emilys');
  });

  test('Product deserializa snake_case con fieldRename.snake', () {
    const raw = '{"product_id":7,"product_name":"Cuaderno A4","unit_price":3.5}';

    final p = Product.fromJson(jsonDecode(raw) as Map<String, dynamic>);

    expect(p.productId, 7);
    expect(p.productName, 'Cuaderno A4');
    expect(p.unitPrice, 3.5);
    expect(p.toJson()['product_name'], 'Cuaderno A4');
  });
}