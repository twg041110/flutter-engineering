import 'dart:convert';

import 'package:shared_preferences/shared_preferences.dart';

import 'default_categories.dart';
import 'models.dart';

const _key = 'app_data';

/// 저장된 데이터를 불러온다. 저장한 적이 없으면 첫 실행 상태를 돌려준다.
Future<AppData> loadAppData() async {
  final prefs = await SharedPreferences.getInstance();
  final text = prefs.getString(_key);
  if (text == null) {
    return const AppData(
      baseDay: null,
      categories: defaultCategories,
      entries: [],
    );
  }
  return AppData.fromJson(jsonDecode(text));
}

/// 전체 데이터를 JSON 문자열 하나로 바꿔 저장한다.
Future<void> saveAppData(AppData data) async {
  final prefs = await SharedPreferences.getInstance();
  await prefs.setString(_key, jsonEncode(data.toJson()));
}
