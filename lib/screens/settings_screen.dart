import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';
import 'common.dart';

/// 설정 화면 (6-6): 기준일 변경, 카테고리별 한도 변경(이번 기간부터 적용)
class SettingsScreen extends StatefulWidget {
  final AppData data;
  final ValueChanged<AppData> onChanged;

  const SettingsScreen({super.key, required this.data, required this.onChanged});

  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  // 이번 기간(오늘이 속한 기간). 한도는 항상 이 기간 키에 저장한다 (4-13)
  late final Period _period = periodFor(widget.data.baseDay!, DateTime.now());
  late final List<TextEditingController> _controllers = [
    for (final c in widget.data.categories)
      TextEditingController(text: limitFor(c, periodKey(_period))?.toString() ?? ''),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  void _changeLimit(int i, String text) {
    setState(() {}); // 오류 문구를 다시 그림
    if (!isValidLimitInput(text)) return; // 잘못된 값은 저장하지 않음
    final categories = [...widget.data.categories];
    final t = text.trim();
    categories[i] = setLimit(
        categories[i], periodKey(_period), t.isEmpty ? null : parseAmount(t));
    widget.onChanged(AppData(
        baseDay: widget.data.baseDay,
        categories: categories,
        entries: widget.data.entries));
  }

  @override
  Widget build(BuildContext context) {
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
      children: [
        const Text('설정', style: kTitleStyle),
        const SizedBox(height: 24),
        const Text('한 달이 시작되는 날', style: kLabelStyle),
        const SizedBox(height: 8),
        BaseDayDropdown(
          value: widget.data.baseDay!,
          onChanged: (d) => widget.onChanged(AppData(
              baseDay: d,
              categories: widget.data.categories,
              entries: widget.data.entries)),
        ),
        const SizedBox(height: 32),
        const Text('카테고리별 한 달 한도',
            style: TextStyle(
                fontSize: 17, fontWeight: FontWeight.w700, color: kText)),
        const SizedBox(height: 4),
        Text('바꾼 한도는 ${_period.start.month}월부터 적용돼요', style: kLabelStyle),
        const SizedBox(height: 12),
        for (var i = 0; i < _controllers.length; i++)
          LimitField(
            category: widget.data.categories[i],
            controller: _controllers[i],
            onChanged: (text) => _changeLimit(i, text),
          ),
      ],
    );
  }
}
