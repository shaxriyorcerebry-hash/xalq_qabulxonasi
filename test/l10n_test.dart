import 'package:flutter_test/flutter_test.dart';
import 'package:xalq_qabulxonasi/core/l10n.dart';

void main() {
  test('rus tilida ariza atamasi заявление sifatida ko‘rsatiladi', () {
    final t = Tr(Lang.ru);

    expect(t.navMurojaat, 'Посмотреть заявления');
    expect(t.aiRouteBtn, 'Отправить заявление');
    expect(t.arizaTitle, 'Отправить заявление');
    expect(t.drawerAriza, 'Отправить заявление');
    expect(t.arizaSuccess, startsWith('Ваше заявление принято.'));
  });
}
