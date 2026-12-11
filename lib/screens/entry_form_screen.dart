import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../budget_calc.dart';
import '../models.dart';
import 'common.dart';

/// 입력 화면 (6-4): 지출·수입 추가, 카테고리 추가(+).
/// entry를 넘기면 그 값이 채워진 '기록 수정' 화면이 된다 (6-5)
class EntryFormScreen extends StatefulWidget {
  final AppData data;
  final ValueChanged<AppData> onChanged;
  final Entry? entry; // 수정할 기록. 새로 추가할 때는 null

  const EntryFormScreen({
    super.key,
    required this.data,
    required this.onChanged,
    this.entry,
  });

  @override
  State<EntryFormScreen> createState() => _EntryFormScreenState();
}

class _EntryFormScreenState extends State<EntryFormScreen> {
  // 이 화면에서 추가한 카테고리도 바로 보이도록 목록을 따로 가진다
  late List<Category> _categories = widget.data.categories;
  final _today = DateUtils.dateOnly(DateTime.now());
  late DateTime _date = widget.entry?.date ?? _today;
  late EntryType _type = widget.entry?.type ?? EntryType.expense;
  late String? _categoryId = widget.entry?.categoryId;
  late final _amount = TextEditingController(
    text: widget.entry == null ? '' : '${formatNumber(widget.entry!.amount)}원',
  );
  late final _memo = TextEditingController(text: widget.entry?.memo ?? '');

  @override
  void dispose() {
    _amount.dispose();
    _memo.dispose();
    super.dispose();
  }

  int? get _parsedAmount =>
      parseAmount(_amount.text.replaceAll(RegExp(r'[^0-9]'), ''));

  bool get _canSave =>
      _parsedAmount != null &&
      (_type == EntryType.income || _categoryId != null);

  AppData _withCategories(List<Entry> entries) => AppData(
    baseDay: widget.data.baseDay,
    categories: _categories,
    entries: entries,
  );

  void _save() {
    final memo = _memo.text.trim();
    final old = widget.entry;
    final expense = _type == EntryType.expense;
    final entry = Entry(
      id: old?.id ?? 'e_${DateTime.now().microsecondsSinceEpoch}', // 수정이면 id 유지
      type: _type,
      amount: _parsedAmount!,
      date: _date,
      categoryId: expense ? _categoryId : null,
      memo: memo.isEmpty ? null : memo,
      regret: expense && (old?.regret ?? false), // 수입으로 바꾸면 후회도 지움
    );
    final entries = widget.data.entries;
    widget.onChanged(
      _withCategories(
        old == null ? [...entries, entry] : replaceEntry(entries, entry),
      ),
    );
    Navigator.pop(context);
  }

  Future<void> _pickDate() async {
    // 고를 수 있는 가장 오래된 기간(4-11)의 시작일 ~ 오늘 (미래 불가, 4-9)
    final first = selectablePeriods(widget.data.baseDay!, _today).last.start;
    final picked = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: first,
      lastDate: _today,
    );
    if (picked != null) setState(() => _date = picked);
  }

  Future<void> _addCategory() async {
    final added = await showDialog<Category>(
      context: context,
      builder: (_) => _AddCategoryDialog(categories: _categories),
    );
    if (added == null) return;
    setState(() {
      _categories = [..._categories, added];
      _categoryId = added.id; // 추가하면 바로 선택
    });
    widget.onChanged(_withCategories(widget.data.entries)); // 카테고리는 바로 저장
  }

  String get _dateLabel {
    final day = _date == _today ? '오늘' : '월화수목금토일'[_date.weekday - 1];
    return '${_date.month}월 ${_date.day}일 ($day)';
  }

  @override
  Widget build(BuildContext context) {
    final amountError = _amount.text.isNotEmpty && _parsedAmount == null;
    return Scaffold(
      appBar: AppBar(
        leading: IconButton(
          icon: const Icon(Icons.close),
          onPressed: () => Navigator.pop(context),
        ),
        title: Text(widget.entry == null ? '기록 추가' : '기록 수정'),
      ),
      body: SafeArea(
        child: Column(
          children: [
            Expanded(
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 8),
                children: [
                  // 종류·금액 / 날짜·카테고리 / 내용을 각각 흰 카드에 (6-1 카드형)
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _typeSwitch(),
                        const SizedBox(height: 24),
                        const Text('금액', style: kLabelStyle),
                        TextField(
                          key: const ValueKey('amount'),
                          controller: _amount,
                          keyboardType: TextInputType.number,
                          inputFormatters: [_CommaFormatter()],
                          onChanged: (_) => setState(() {}),
                          style: const TextStyle(
                            fontSize: 30,
                            fontWeight: FontWeight.w700,
                            color: kText,
                          ),
                          decoration: InputDecoration(
                            hintText: '0원',
                            contentPadding: const EdgeInsets.symmetric(
                              vertical: 8,
                            ),
                            enabledBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: amountError ? kRedText : kPrimary,
                              ),
                            ),
                            focusedBorder: UnderlineInputBorder(
                              borderSide: BorderSide(
                                color: amountError ? kRedText : kPrimary,
                                width: 2,
                              ),
                            ),
                          ),
                        ),
                        if (amountError)
                          const Padding(
                            padding: EdgeInsets.only(top: 6),
                            child: Text(
                              '1원 ~ 1억 원 사이로 입력해 주세요',
                              style: TextStyle(fontSize: 12, color: kRedText),
                            ),
                          ),
                      ],
                    ),
                  ),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('날짜', style: kLabelStyle),
                        const SizedBox(height: 8),
                        InkWell(
                          onTap: _pickDate,
                          borderRadius: BorderRadius.circular(10),
                          child: Container(
                            padding: const EdgeInsets.all(14),
                            decoration: BoxDecoration(
                              border: Border.all(color: kLine),
                              borderRadius: BorderRadius.circular(10),
                            ),
                            child: Row(
                              children: [
                                Expanded(
                                  child: Text(
                                    _dateLabel,
                                    style: const TextStyle(fontSize: 16),
                                  ),
                                ),
                                const Icon(
                                  Icons.calendar_today_outlined,
                                  size: 18,
                                  color: kSubText,
                                ),
                              ],
                            ),
                          ),
                        ),
                        if (_type == EntryType.expense) ...[
                          const SizedBox(height: 24),
                          const Text('카테고리', style: kLabelStyle),
                          const SizedBox(height: 8),
                          Wrap(
                            spacing: 8,
                            runSpacing: 8,
                            children: [
                              for (final c in _categories) _chip(c),
                              _addChip(),
                            ],
                          ),
                        ],
                      ],
                    ),
                  ),
                  AppCard(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        const Text('내용 (선택)', style: kLabelStyle),
                        const SizedBox(height: 8),
                        TextField(
                          key: const ValueKey('memo'),
                          controller: _memo,
                          decoration: const InputDecoration(
                            hintText: '예: 배달 치킨',
                          ),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 16),
              child: FilledButton(
                onPressed: _canSave ? _save : null,
                child: const Text('저장'),
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// 맨 위 `지출 | 수입` 전환
  Widget _typeSwitch() {
    Widget tab(EntryType type, String label) {
      final selected = _type == type;
      return Expanded(
        child: GestureDetector(
          onTap: () => setState(() => _type = type),
          child: Container(
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: selected ? Colors.white : Colors.transparent,
              borderRadius: BorderRadius.circular(9),
            ),
            child: Text(
              label,
              style: TextStyle(
                fontSize: 15,
                fontWeight: selected ? FontWeight.w700 : FontWeight.w400,
                color: selected ? kText : kSubText,
              ),
            ),
          ),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(4),
      decoration: BoxDecoration(
        color: kBoxBg,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        children: [tab(EntryType.expense, '지출'), tab(EntryType.income, '수입')],
      ),
    );
  }

  Widget _chip(Category c) {
    final selected = _categoryId == c.id;
    final (icon, color) = CategoryIcon.of(c);
    return InkWell(
      onTap: () => setState(() => _categoryId = c.id),
      borderRadius: BorderRadius.circular(22),
      child: Container(
        height: 44,
        padding: const EdgeInsets.symmetric(horizontal: 16),
        decoration: BoxDecoration(
          color: selected ? kPrimary : Colors.white,
          border: Border.all(color: selected ? kPrimary : kLine),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Center(
          widthFactor: 1, // 글자 너비만큼만 차지
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(icon, size: 16, color: selected ? Colors.white : color),
              const SizedBox(width: 6),
              Text.rich(
                TextSpan(
                  text: c.name,
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: selected ? FontWeight.w600 : FontWeight.w400,
                    color: selected ? Colors.white : kText,
                  ),
                  children: [
                    if (c.isFixed)
                      TextSpan(
                        text: ' 고정',
                        style: TextStyle(
                          fontSize: 11,
                          color: selected ? Colors.white70 : kSubText,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _addChip() {
    return InkWell(
      key: const ValueKey('add_category'),
      onTap: _addCategory,
      customBorder: const CircleBorder(),
      child: Container(
        width: 44,
        height: 44,
        decoration: BoxDecoration(
          shape: BoxShape.circle,
          border: Border.all(color: kPrimary),
        ),
        child: const Icon(Icons.add, size: 20, color: kPrimary),
      ),
    );
  }
}

/// 숫자만 남기고 천 단위 쉼표와 '원'을 붙인다: 28000 → 28,000원 (커서는 '원' 앞)
class _CommaFormatter extends TextInputFormatter {
  @override
  TextEditingValue formatEditUpdate(
    TextEditingValue oldValue,
    TextEditingValue newValue,
  ) {
    final digits = newValue.text.replaceAll(RegExp(r'[^0-9]'), '');
    if (digits.length > 12) return oldValue; // 너무 긴 숫자는 막음
    if (digits.isEmpty) return TextEditingValue.empty;
    final number = formatNumber(int.parse(digits));
    return TextEditingValue(
      text: '$number원',
      selection: TextSelection.collapsed(offset: number.length),
    );
  }
}

/// `+` 카테고리 추가 창: 이름 + 고정/변동(기본 변동) (4-12)
class _AddCategoryDialog extends StatefulWidget {
  final List<Category> categories;
  const _AddCategoryDialog({required this.categories});

  @override
  State<_AddCategoryDialog> createState() => _AddCategoryDialogState();
}

class _AddCategoryDialogState extends State<_AddCategoryDialog> {
  final _name = TextEditingController();
  bool _isFixed = false;

  @override
  void dispose() {
    _name.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final name = validateCategoryName(_name.text, widget.categories);
    return AlertDialog(
      backgroundColor: Colors.white,
      title: const Text('카테고리 추가'),
      content: Column(
        mainAxisSize: MainAxisSize.min,
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          CategoryNameField(
            controller: _name,
            valid: name != null,
            onChanged: () => setState(() {}),
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              ChoiceChip(
                label: const Text('변동'),
                selected: !_isFixed,
                onSelected: (_) => setState(() => _isFixed = false),
              ),
              const SizedBox(width: 8),
              ChoiceChip(
                label: const Text('고정'),
                selected: _isFixed,
                onSelected: (_) => setState(() => _isFixed = true),
              ),
            ],
          ),
        ],
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('취소'),
        ),
        TextButton(
          onPressed: name == null
              ? null
              : () => Navigator.pop(
                  context,
                  newCategory(name, _isFixed, DateTime.now()),
                ),
          child: const Text('추가'),
        ),
      ],
    );
  }
}
