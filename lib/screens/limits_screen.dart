import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';
import 'common.dart';

/// 설정 › 카테고리별 한도 (6-6): 이번 기간 한도를 보여 주고, 바꾸면 이번 기간부터 적용 (4-13)
class LimitsScreen extends StatefulWidget {
  final AppData data;
  final ValueChanged<AppData> onChanged;

  const LimitsScreen({super.key, required this.data, required this.onChanged});

  @override
  State<LimitsScreen> createState() => _LimitsScreenState();
}

class _LimitsScreenState extends State<LimitsScreen> {
  // 이번 기간(오늘이 속한 기간). 한도는 항상 이 기간 키에 저장한다 (4-13)
  late final Period _period = periodFor(widget.data.baseDay!, DateTime.now());
  // 여러 칸을 연달아 바꿔도 앞에서 바꾼 값이 남도록 목록을 따로 가진다
  late final List<Category> _categories = [...widget.data.categories];
  late final List<TextEditingController> _controllers = [
    for (final c in _categories)
      TextEditingController(
        text: limitFor(c, periodKey(_period))?.toString() ?? '',
      ),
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
    final t = text.trim();
    _categories[i] = setLimit(
      _categories[i],
      periodKey(_period),
      t.isEmpty ? null : parseAmount(t),
    );
    widget.onChanged(
      AppData(
        baseDay: widget.data.baseDay,
        categories: [..._categories],
        entries: widget.data.entries,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('카테고리별 한도')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
        children: [
          Padding(
            padding: const EdgeInsets.only(left: 4),
            child: Text(
              '바꾼 한도는 ${_period.start.month}월부터 적용돼요',
              style: kLabelStyle,
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
            child: Column(
              children: [
                for (var i = 0; i < _controllers.length; i++)
                  LimitField(
                    category: _categories[i],
                    controller: _controllers[i],
                    onChanged: (text) => _changeLimit(i, text),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}
