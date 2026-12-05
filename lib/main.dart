import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'screens/common.dart';
import 'screens/onboarding_screen.dart';
import 'screens/settings_screen.dart';
import 'storage.dart';

void main() => runApp(const RegretBudgetApp());

/// 앱 맨 위 위젯. 모든 화면이 같이 쓰는 데이터(AppData)를 여기서 가진다.
/// 화면들은 데이터를 바꿀 때 _update를 불러서 알려 준다 (CLAUDE.md 2장 상태 처리).
class RegretBudgetApp extends StatefulWidget {
  const RegretBudgetApp({super.key});

  @override
  State<RegretBudgetApp> createState() => _RegretBudgetAppState();
}

class _RegretBudgetAppState extends State<RegretBudgetApp> {
  AppData? _data; // 저장소에서 불러오기 전에는 null
  int _tab = 0; // 0: 홈, 1: 내역, 2: 설정

  @override
  void initState() {
    super.initState();
    loadAppData().then((data) => setState(() => _data = data));
  }

  /// 데이터가 바뀌면 화면을 다시 그리고 기기에 저장한다.
  void _update(AppData data) {
    setState(() => _data = data);
    saveAppData(data);
  }

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: appTheme(),
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    final data = _data;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (data.baseDay == null) {
      return OnboardingScreen(data: data, onDone: _update);
    }
    return Scaffold(
      body: SafeArea(
        child: [
          const Center(child: Text('홈 화면은 6단계에서 만들어요')),
          const Center(child: Text('내역 화면은 7단계에서 만들어요')),
          // 기준일이 바뀌면 이번 기간도 바뀌므로 설정 화면을 새로 만든다
          SettingsScreen(
              key: ValueKey(data.baseDay), data: data, onChanged: _update),
        ][_tab],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration:
            const BoxDecoration(border: Border(top: BorderSide(color: kLine))),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: '홈'),
            NavigationDestination(icon: Icon(Icons.notes_rounded), label: '내역'),
            NavigationDestination(
                icon: Icon(Icons.settings_outlined), label: '설정'),
          ],
        ),
      ),
    );
  }
}
