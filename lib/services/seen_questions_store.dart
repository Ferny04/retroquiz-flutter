import 'package:flutter/services.dart';
import 'package:shared_preferences/shared_preferences.dart';

class SeenQuestionsStore {
  const SeenQuestionsStore();

  String _key(String userId) => 'retroquiz.seen_questions.$userId';

  Future<Set<String>> load(String userId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      return preferences.getStringList(_key(userId))?.toSet() ?? {};
    } on MissingPluginException {
      return {};
    } on PlatformException {
      return {};
    }
  }

  Future<void> record(String userId, String questionId) async {
    try {
      final preferences = await SharedPreferences.getInstance();
      final key = _key(userId);
      final ids = preferences.getStringList(key)?.toSet() ?? <String>{};
      // SharedPreferences actualiza su caché antes de esperar la escritura.
      if (ids.add(questionId)) {
        await preferences.setStringList(key, ids.toList());
      }
    } on MissingPluginException {
      // El historial es opcional para jugar.
    } on PlatformException {
      // Una falla de almacenamiento no interrumpe el cuestionario.
    }
  }
}
