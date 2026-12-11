import 'package:material_ui/material_ui.dart';

import '../default_categories.dart';
import '../models.dart';
import 'category_manage_screen.dart';
import 'common.dart';
import 'limits_screen.dart';

/// 설정 화면 (6-6): 한 줄씩 누르면 들어가는 목록
class SettingsScreen extends StatelessWidget {
  final AppData data;
  final ValueChanged<AppData> onChanged;

  const SettingsScreen({
    super.key,
    required this.data,
    required this.onChanged,
  });

  Future<void> _pickBaseDay(BuildContext context) async {
    final day = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) => ListView(
        children: [
          for (var d = 1; d <= 28; d++)
            ListTile(
              title: Text('$d일'),
              trailing: d == data.baseDay
                  ? const Icon(Icons.check, color: kPrimary)
                  : null,
              onTap: () => Navigator.pop(context, d),
            ),
        ],
      ),
    );
    if (day == null || day == data.baseDay || !context.mounted) return;
    final ok = await _confirm(
      context,
      '기준일을 바꿀까요?',
      '기준일을 바꾸면 기록이 새 기간으로 다시 묶여요',
      '바꾸기',
    );
    if (ok) {
      onChanged(
        AppData(
          baseDay: day,
          categories: data.categories,
          entries: data.entries,
        ),
      );
    }
  }

  Future<void> _reset(BuildContext context) async {
    final ok = await _confirm(
      context,
      '모든 데이터를 지울까요?',
      '모든 기록과 설정이 지워져요. 되돌릴 수 없어요',
      '지우기',
    );
    // 첫 실행 전 상태로 저장 → 앱이 첫 실행 화면을 보여 준다
    if (ok) {
      onChanged(
        const AppData(
          baseDay: null,
          categories: defaultCategories,
          entries: [],
        ),
      );
    }
  }

  Future<bool> _confirm(
    BuildContext context,
    String title,
    String message,
    String action,
  ) async {
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: Colors.white,
        title: Text(title),
        content: Text(message),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('취소'),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(action),
          ),
        ],
      ),
    );
    return ok ?? false;
  }

  void _open(BuildContext context, Widget screen) =>
      Navigator.push(context, MaterialPageRoute(builder: (_) => screen));

  @override
  Widget build(BuildContext context) {
    const chevron = Icon(Icons.chevron_right, color: kSubText);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
      children: [
        const Padding(
          padding: EdgeInsets.fromLTRB(4, 16, 4, 8),
          child: Text('설정', style: kTitleStyle),
        ),
        ..._group('가계부', [
          _row(
            '한 달이 시작되는 날',
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  '${data.baseDay}일',
                  style: const TextStyle(fontSize: 15, color: kSubText),
                ),
                chevron,
              ],
            ),
            onTap: () => _pickBaseDay(context),
          ),
          _row(
            '카테고리별 한도',
            trailing: chevron,
            onTap: () =>
                _open(context, LimitsScreen(data: data, onChanged: onChanged)),
          ),
          _row(
            '카테고리 관리',
            trailing: chevron,
            onTap: () => _open(
              context,
              CategoryManageScreen(data: data, onChanged: onChanged),
            ),
          ),
        ]),
        ..._group('데이터', [
          _row('모든 데이터 지우기', color: kRedText, onTap: () => _reset(context)),
        ]),
        ..._group('앱 정보', [
          _row(
            '버전',
            trailing: const Text(
              '1.0.0',
              style: TextStyle(fontSize: 15, color: kSubText),
            ),
          ),
        ]),
      ],
    );
  }

  /// 작은 묶음 제목 + 줄들을 담은 흰 카드 (줄 사이는 가는 구분선)
  List<Widget> _group(String title, List<Widget> rows) => [
    Padding(
      padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
      child: Text(title, style: kLabelStyle),
    ),
    AppCard(
      padding: EdgeInsets.zero,
      child: Column(
        children: [
          for (var i = 0; i < rows.length; i++) ...[
            if (i > 0)
              const Divider(height: 1, color: kLine, indent: 20, endIndent: 20),
            rows[i],
          ],
        ],
      ),
    ),
  ];

  Widget _row(
    String title, {
    Widget? trailing,
    VoidCallback? onTap,
    Color color = kText,
  }) => ListTile(
    contentPadding: const EdgeInsets.fromLTRB(20, 4, 12, 4),
    title: Text(title, style: TextStyle(fontSize: 16, color: color)),
    trailing: trailing,
    onTap: onTap,
  );
}
