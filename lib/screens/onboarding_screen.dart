import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';
import 'common.dart';

/// 첫 실행 화면 (6-2): ① 기준일 → ② 카테고리별 한도 → 시작하기
class OnboardingScreen extends StatefulWidget {
  final AppData data;
  final ValueChanged<AppData> onDone;

  const OnboardingScreen({super.key, required this.data, required this.onDone});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  int _step = 0; // 0: 기준일, 1: 한도
  int _baseDay = 1;
  late final List<TextEditingController> _controllers = List.generate(
    widget.data.categories.length,
    (_) => TextEditingController(),
  );

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _start() {
    // 한도는 이번 기간 키에 저장한다 (4-13). 빈칸은 기록하지 않음 = 한도 없음
    final key = periodKey(periodFor(_baseDay, DateTime.now()));
    final categories = [
      for (var i = 0; i < _controllers.length; i++)
        _controllers[i].text.trim().isEmpty
            ? widget.data.categories[i]
            : setLimit(
                widget.data.categories[i],
                key,
                parseAmount(_controllers[i].text.trim()),
              ),
    ];
    widget.onDone(
      AppData(
        baseDay: _baseDay,
        categories: categories,
        entries: widget.data.entries,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final allValid = _controllers.every((c) => isValidLimitInput(c.text));
    return Scaffold(
      body: SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 32, 16, 16),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Expanded(child: _step == 0 ? _baseDayStep() : _limitStep()),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: _step == 0
                    ? () => setState(() => _step = 1)
                    : (allValid ? _start : null),
                child: Text(_step == 0 ? '다음' : '시작하기'),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _baseDayStep() {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('한 달이 시작되는 날을 골라 주세요', style: kTitleStyle),
        const SizedBox(height: 8),
        const Text(
          '월급날이나 용돈 받는 날로 하면 편해요. 1~28일 중에서 고를 수 있어요.',
          style: TextStyle(fontSize: 14, color: kSubText),
        ),
        const SizedBox(height: 28),
        AppCard(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('기준일', style: kLabelStyle),
              const SizedBox(height: 8),
              BaseDayDropdown(
                value: _baseDay,
                onChanged: (d) => setState(() => _baseDay = d),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _limitStep() {
    return ListView(
      children: [
        const Text('카테고리별 한 달 한도', style: kTitleStyle),
        const SizedBox(height: 8),
        const Text(
          '전부 비워도 돼요. 설정에서 언제든 바꿀 수 있어요.',
          style: TextStyle(fontSize: 14, color: kSubText),
        ),
        const SizedBox(height: 20),
        AppCard(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
          child: Column(
            children: [
              for (var i = 0; i < _controllers.length; i++)
                LimitField(
                  category: widget.data.categories[i],
                  controller: _controllers[i],
                  onChanged: (_) => setState(() {}),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
