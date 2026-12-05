import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';

/// 카테고리 한 개의 월 한도 입력칸 (첫 실행·설정 화면에서 같이 씀)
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
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: TextField(
        controller: controller,
        keyboardType: TextInputType.number,
        onChanged: onChanged,
        decoration: InputDecoration(
          labelText: category.name,
          hintText: '비워 두면 한도 없음',
          suffixText: category.isFixed ? '원 · 고정' : '원',
          errorText: isValidLimitInput(controller.text)
              ? null
              : '1원 ~ 1억 원 사이로 입력해 주세요',
        ),
      ),
    );
  }
}
