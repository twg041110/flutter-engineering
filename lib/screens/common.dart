import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';

// ── CLAUDE.md 6-1 디자인 기준 (중간발표 시안) ──

const kText = Color(0xFF191B1F); // 기본 글자
const kSubText = Color(0xFF6B7076); // 보조 글자
const kLine = Color(0xFFEEF0F2); // 구분선·입력칸 테두리
const kBoxBg = Color(0xFFF5F6F7); // 연한 박스 배경
const kPrimary = Color(0xFF1E6FD9); // 주 색
const kRedText = Color(0xFFC5221F); // 빨강 글자
const kRedBar = Color(0xFFD93025); // 빨강 막대
const kFixedBar = Color(0xFFA9AEB4); // 고정비 막대
const kPurple = Color(0xFF6E4BB8); // 후회 버튼·태그
const kPurpleText = Color(0xFF5A3A9E); // 후회 글자
const kPurpleTag = Color(0xFFECE6F6); // 후회 태그 배경
const kPageBg = Color(0xFFF2F4F6); // 카드형 화면 바탕 (흰 카드가 떠 보이게)

const kTitleStyle = TextStyle(
  fontSize: 24,
  fontWeight: FontWeight.w700,
  color: kText,
);
const kLabelStyle = TextStyle(fontSize: 13, color: kSubText);

final _box = OutlineInputBorder(
  borderRadius: BorderRadius.circular(10),
  borderSide: const BorderSide(color: kLine),
);

/// 앱 전체 테마: 회색 바탕 + 흰 카드(6-1 카드형), 연한 테두리 입력칸, 파란 버튼, 담백한 아래 탭
ThemeData appTheme() => ThemeData(
  colorScheme: ColorScheme.fromSeed(
    seedColor: kPrimary,
    primary: kPrimary,
    surface: Colors.white,
  ),
  scaffoldBackgroundColor: kPageBg,
  appBarTheme: const AppBarTheme(
    backgroundColor: kPageBg,
    surfaceTintColor: Colors.transparent,
    foregroundColor: kText,
    centerTitle: false,
    titleSpacing: 0,
    titleTextStyle: TextStyle(
      fontSize: 18,
      fontWeight: FontWeight.w700,
      color: kText,
    ),
  ),
  inputDecorationTheme: InputDecorationTheme(
    isDense: true,
    contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
    hintStyle: const TextStyle(color: Color(0xFFA9AEB4)),
    enabledBorder: _box,
    focusedBorder: _box.copyWith(
      borderSide: const BorderSide(color: kPrimary, width: 1.5),
    ),
  ),
  filledButtonTheme: FilledButtonThemeData(
    style: FilledButton.styleFrom(
      backgroundColor: kPrimary,
      disabledBackgroundColor: const Color(0xFFD5D8DC), // 회색 바탕 위에서도 보이게
      minimumSize: const Size.fromHeight(54),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      textStyle: const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
    ),
  ),
  navigationBarTheme: NavigationBarThemeData(
    backgroundColor: Colors.white,
    surfaceTintColor: Colors.transparent,
    indicatorColor: Colors.transparent,
    overlayColor: const WidgetStatePropertyAll(Colors.transparent),
    height: 64,
    iconTheme: WidgetStateProperty.resolveWith(
      (s) => IconThemeData(
        color: s.contains(WidgetState.selected) ? kPrimary : kSubText,
      ),
    ),
    labelTextStyle: WidgetStateProperty.resolveWith(
      (s) => TextStyle(
        fontSize: 12,
        color: s.contains(WidgetState.selected) ? kPrimary : kSubText,
      ),
    ),
  ),
);

/// 기준일(1~28일) 고르는 박스 (첫 실행·설정 화면에서 같이 씀)
class BaseDayDropdown extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const BaseDayDropdown({
    super.key,
    required this.value,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14),
      decoration: BoxDecoration(
        border: Border.all(color: kLine),
        borderRadius: BorderRadius.circular(10),
      ),
      child: DropdownButton<int>(
        value: value,
        isExpanded: true,
        underline: const SizedBox(),
        items: [
          for (var d = 1; d <= 28; d++)
            DropdownMenuItem(value: d, child: Text('$d일')),
        ],
        onChanged: (d) => onChanged(d!),
      ),
    );
  }
}

/// 카테고리 한 개의 월 한도 입력 줄 (첫 실행·설정 화면에서 같이 씀)
class LimitField extends StatelessWidget {
  final Category category;
  final TextEditingController controller;
  final ValueChanged<String> onChanged;

  const LimitField({
    super.key,
    required this.category,
    required this.controller,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    final valid = isValidLimitInput(controller.text);
    final red = _box.copyWith(borderSide: const BorderSide(color: kRedText));
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.end,
        children: [
          Row(
            children: [
              CategoryIcon(category),
              const SizedBox(width: 12),
              Expanded(
                child: Text.rich(
                  TextSpan(
                    text: category.name,
                    style: const TextStyle(fontSize: 16, color: kText),
                    children: [
                      if (category.isFixed)
                        const TextSpan(
                          text: '  고정',
                          style: TextStyle(fontSize: 12, color: kSubText),
                        ),
                    ],
                  ),
                ),
              ),
              SizedBox(
                width: 170,
                child: TextField(
                  key: ValueKey('limit_${category.id}'),
                  controller: controller,
                  keyboardType: TextInputType.number,
                  textAlign: TextAlign.right,
                  onChanged: onChanged,
                  decoration: InputDecoration(
                    hintText: '한도 없음',
                    suffixText: '원',
                    enabledBorder: valid ? null : red,
                    focusedBorder: valid ? null : red,
                  ),
                ),
              ),
            ],
          ),
          if (!valid)
            const Padding(
              padding: EdgeInsets.only(top: 4),
              child: Text(
                '1원 ~ 1억 원 사이로 입력해 주세요',
                style: TextStyle(fontSize: 12, color: kRedText),
              ),
            ),
        ],
      ),
    );
  }
}

/// 카테고리 이름 입력칸 (추가·이름 수정 창에서 같이 씀). 잘못된 이름이면 안내 문구
class CategoryNameField extends StatelessWidget {
  final TextEditingController controller;
  final bool valid;
  final VoidCallback onChanged;

  const CategoryNameField({
    super.key,
    required this.controller,
    required this.valid,
    required this.onChanged,
  });

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        TextField(
          key: const ValueKey('category_name'),
          controller: controller,
          autofocus: true,
          onChanged: (_) => onChanged(),
          decoration: const InputDecoration(hintText: '이름 (1~10자)'),
        ),
        if (!valid && controller.text.isNotEmpty)
          const Padding(
            padding: EdgeInsets.only(top: 6),
            child: Text(
              '1~10자, 다른 카테고리와 겹치지 않게 입력해 주세요',
              style: TextStyle(fontSize: 12, color: kRedText),
            ),
          ),
      ],
    );
  }
}

/// 홈·내역 맨 위: 제목 + `‹ 11월 ›` + 기간 (4-11). 이름을 누르면 최근 12개 기간 목록
class PeriodHeader extends StatelessWidget {
  final String title;
  final List<Period> periods; // 최신이 0번
  final int index; // 지금 보는 기간
  final ValueChanged<int> onChanged;

  const PeriodHeader({
    super.key,
    required this.title,
    required this.periods,
    required this.index,
    required this.onChanged,
  });

  Future<void> _pick(BuildContext context) async {
    final picked = await showModalBottomSheet<int>(
      context: context,
      backgroundColor: Colors.white,
      builder: (context) => ListView(
        children: [
          for (var i = 0; i < periods.length; i++)
            ListTile(
              title: Text(
                '${periods[i].start.year}년 ${periods[i].start.month}월',
              ),
              subtitle: Text(periodRange(periods[i]), style: kLabelStyle),
              trailing: i == index
                  ? const Icon(Icons.check, color: kPrimary)
                  : null,
              onTap: () => Navigator.pop(context, i),
            ),
        ],
      ),
    );
    if (picked != null) onChanged(picked);
  }

  @override
  Widget build(BuildContext context) {
    final p = periods[index];
    Widget arrow(IconData icon, bool enabled, int to) => IconButton(
      icon: Icon(icon),
      iconSize: 22,
      color: kText,
      disabledColor: const Color(0xFFC9CDD2),
      constraints: const BoxConstraints(minWidth: 44, minHeight: 44),
      padding: EdgeInsets.zero,
      onPressed: enabled ? () => onChanged(to) : null,
    );
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: Padding(
            padding: const EdgeInsets.only(top: 8),
            child: Text(title, style: kTitleStyle),
          ),
        ),
        Column(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                arrow(Icons.chevron_left, canGoOlder(index), index + 1),
                GestureDetector(
                  onTap: () => _pick(context),
                  child: Text(
                    periodName(p, DateTime.now()),
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: kText,
                    ),
                  ),
                ),
                arrow(Icons.chevron_right, canGoNewer(index), index - 1),
              ],
            ),
            Padding(
              padding: const EdgeInsets.only(right: 12),
              child: Text(periodRange(p), style: kLabelStyle),
            ),
          ],
        ),
      ],
    );
  }
}

/// 후회 요약 박스 (홈·내역 같은 모양, 4-7)
class RegretSummary extends StatelessWidget {
  final String label; // '이번 달 후회한 지출' / '10월 후회한 지출'
  final int total;
  final int percent;

  const RegretSummary({
    super.key,
    required this.label,
    required this.total,
    required this.percent,
  });

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity, // 장표처럼 가로로 꽉 차게
      padding: const EdgeInsets.fromLTRB(18, 16, 18, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(label, style: kLabelStyle),
          const SizedBox(height: 6),
          if (total == 0)
            const Text(
              '아직 후회한 지출이 없어요',
              style: TextStyle(fontSize: 15, color: kSubText),
            )
          else ...[
            Text(
              '${formatNumber(total)}원',
              style: const TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: kPurpleText,
              ),
            ),
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
              decoration: BoxDecoration(
                color: kPurpleTag,
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '변동비의 $percent%',
                style: const TextStyle(
                  fontSize: 12,
                  fontWeight: FontWeight.w600,
                  color: kPurpleText,
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }
}

/// 카테고리 아이콘: 색 동그라미 안 아이콘. 고정비는 회색, 직접 추가한 카테고리는 공통 아이콘, null이면 수입
class CategoryIcon extends StatelessWidget {
  final Category? category;
  const CategoryIcon(this.category, {super.key});

  static const _icons = {
    'food': (Icons.restaurant, Color(0xFFF08C2E)),
    'cafe': (Icons.local_cafe, Color(0xFFA0703C)),
    'transport': (Icons.directions_bus, Color(0xFF22A06B)),
    'shopping': (Icons.shopping_bag, Color(0xFFD6457A)),
    'hobby': (Icons.sports_esports, Color(0xFF1A9FB0)),
    'etc': (Icons.more_horiz, Color(0xFF8B95A1)),
    'rent': (Icons.home, kFixedBar),
    'phone': (Icons.smartphone, kFixedBar),
    'subscription': (Icons.subscriptions, kFixedBar),
  };

  /// 카테고리의 아이콘과 색 (입력 화면 칩에서도 씀)
  static (IconData, Color) of(Category category) =>
      _icons[category.id] ??
      (Icons.label, category.isFixed ? kFixedBar : kPrimary);

  @override
  Widget build(BuildContext context) {
    final c = category;
    final (icon, color) = c == null ? (Icons.savings, kPrimary) : of(c);
    return Container(
      width: 40,
      height: 40,
      decoration: BoxDecoration(
        color: color.withValues(alpha: 0.14),
        shape: BoxShape.circle,
      ),
      child: Icon(icon, size: 20, color: color),
    );
  }
}

/// 흰색 둥근 카드 (6-1 카드형). Material이라 안의 줄을 누르면 물결이 카드 위에 보인다
class AppCard extends StatelessWidget {
  final Widget child;
  final EdgeInsets padding;

  const AppCard({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
  });

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Material(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        clipBehavior: Clip.antiAlias,
        child: Padding(padding: padding, child: child),
      ),
    );
  }
}
