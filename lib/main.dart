import 'package:material_ui/material_ui.dart';

import 'models.dart';
import 'screens/common.dart';
import 'screens/entry_form_screen.dart';
import 'screens/history_screen.dart';
import 'screens/home_screen.dart';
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
  int _periodIndex = 0; // 홈·내역이 함께 보는 기간 (0 = 이번 기간). 앱을 켜면 항상 이번 기간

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
      // 달력·확인 버튼 같은 Flutter 기본 문구를 한국어로
      locale: const Locale('ko'),
      supportedLocales: const [Locale('ko')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: _buildHome(),
    );
  }

  Widget _buildHome() {
    final data = _data;
    if (data == null) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    if (data.baseDay == null) {
      // 모든 데이터 지우기 후 다시 시작해도 홈 탭부터 보이게 한다
      return OnboardingScreen(
        data: data,
        onDone: (d) {
          _tab = 0;
          _periodIndex = 0;
          _update(d);
        },
      );
    }
    return Scaffold(
      body: SafeArea(
        child: [
          HomeScreen(
            data: data,
            periodIndex: _periodIndex,
            onPeriodChanged: (i) => setState(() => _periodIndex = i),
          ),
          HistoryScreen(
            data: data,
            onChanged: _update,
            periodIndex: _periodIndex,
            onPeriodChanged: (i) => setState(() => _periodIndex = i),
          ),
          SettingsScreen(data: data, onChanged: _update),
        ][_tab],
      ),
      // 홈·내역 오른쪽 아래 파란 + 버튼 → 입력 화면 (6-1)
      floatingActionButton: _tab == 2
          ? null
          : Builder(
              builder: (context) => FloatingActionButton(
                backgroundColor: kPrimary,
                foregroundColor: Colors.white,
                shape: const CircleBorder(),
                onPressed: () => Navigator.push(
                  context,
                  MaterialPageRoute(
                    builder: (_) =>
                        EntryFormScreen(data: data, onChanged: _update),
                  ),
                ),
                child: const Icon(Icons.add),
              ),
            ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: kLine)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(icon: Icon(Icons.home_rounded), label: '홈'),
            NavigationDestination(icon: Icon(Icons.notes_rounded), label: '내역'),
            NavigationDestination(
              icon: Icon(Icons.settings_outlined),
              label: '설정',
            ),
          ],
        ),
      ),
    );
  }
}
