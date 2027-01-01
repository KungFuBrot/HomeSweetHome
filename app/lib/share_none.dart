/// Stands in for share_web.dart where there is no browser.
library;

bool get canShare => false;
Future<bool> share(String text) async => false;
