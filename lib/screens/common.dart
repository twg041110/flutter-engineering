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

const kTitleStyle =
    TextStyle(fontSize: 24, fontWeight: FontWeight.w700, color: kText);
const kLabelStyle = TextStyle(fontSize: 13, color: kSubText);

final _box = OutlineInputBorder(
  borderRadius: BorderRadius.circular(10),
  borderSide: const BorderSide(color: kLine),
);

/// 앱 전체 테마: 흰 배경, 연한 테두리 입력칸, 파란 버튼, 담백한 아래 탭
ThemeData appTheme() => ThemeData(
      colorScheme: ColorScheme.fromSeed(
          seedColor: kPrimary, primary: kPrimary, surface: Colors.white),
      scaffoldBackgroundColor: Colors.white,
      appBarTheme: const AppBarTheme(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        foregroundColor: kText,
        centerTitle: false,
        titleSpacing: 0,
        titleTextStyle: TextStyle(
            fontSize: 18, fontWeight: FontWeight.w700, color: kText),
      ),
      inputDecorationTheme: InputDecorationTheme(
        isDense: true,
        contentPadding:
            const EdgeInsets.symmetric(horizontal: 14, vertical: 14),
        hintStyle: const TextStyle(color: Color(0xFFA9AEB4)),
        enabledBorder: _box,
        focusedBorder: _box.copyWith(
            borderSide: const BorderSide(color: kPrimary, width: 1.5)),
      ),
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: kPrimary,
          disabledBackgroundColor: kLine,
          minimumSize: const Size.fromHeight(54),
          shape:
              RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
          textStyle:
              const TextStyle(fontSize: 16, fontWeight: FontWeight.w700),
        ),
      ),
      navigationBarTheme: NavigationBarThemeData(
        backgroundColor: Colors.white,
        surfaceTintColor: Colors.transparent,
        indicatorColor: Colors.transparent,
        overlayColor: const WidgetStatePropertyAll(Colors.transparent),
        height: 64,
        iconTheme: WidgetStateProperty.resolveWith((s) => IconThemeData(
            color: s.contains(WidgetState.selected) ? kPrimary : kSubText)),
        labelTextStyle: WidgetStateProperty.resolveWith((s) => TextStyle(
            fontSize: 12,
            color: s.contains(WidgetState.selected) ? kPrimary : kSubText)),
      ),
    );

/// 기준일(1~28일) 고르는 박스 (첫 실행·설정 화면에서 같이 씀)
class BaseDayDropdown extends StatelessWidget {
  final int value;
  final ValueChanged<int> onChanged;

  const BaseDayDropdown(
      {super.key, required this.value, required this.onChanged});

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
              Expanded(
                child: Text.rich(TextSpan(
                  text: category.name,
                  style: const TextStyle(fontSize: 16, color: kText),
                  children: [
                    if (category.isFixed)
                      const TextSpan(
                          text: '  고정',
                          style: TextStyle(fontSize: 12, color: kSubText)),
                  ],
                )),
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
              child: Text('1원 ~ 1억 원 사이로 입력해 주세요',
                  style: TextStyle(fontSize: 12, color: kRedText)),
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
            child: Text('1~10자, 다른 카테고리와 겹치지 않게 입력해 주세요',
                style: TextStyle(fontSize: 12, color: kRedText)),
          ),
      ],
    );
  }
}
