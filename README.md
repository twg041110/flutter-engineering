# 후회 지출 가계부

수입·지출을 기록하고, 지나고 보니 아까웠던 지출에 **"후회"를 표시해서 어디서 돈이 새는지 알아채는** 개인용 가계부 앱입니다.
대학교 수업(앱프로그래밍기초) 과제로 Flutter와 Claude Code를 함께 써서 만들었습니다.

## 주요 기능

- **첫 실행 설정**: 한 달이 시작되는 날(1~28일)과 카테고리별 월 한도
- **홈**: 이번 달 남은 돈, 수입·지출 합계, 후회 요약, 카테고리별 예산 막대(쓴 돈 / 한도)
- **입력**: 지출·수입 추가, 카테고리 직접 추가(`+`)
- **내역**: 날짜별 기록, 지출마다 `후회` 버튼, 삭제, 줄을 눌러 수정
- **후회 요약**: 후회한 지출 합계와 변동비 중 비율(예: `45,000원 · 변동비의 23%`)
- **기간 이동**: `‹ 11월 ›`로 최근 12개 기간을 오가며 보기
- **설정**: 기준일·한도 변경(바꾼 달부터 적용), 카테고리 관리, 모든 데이터 지우기

로그인·서버·인터넷 없이 기기 안에만 저장합니다.

## 실행 방법

Flutter가 설치되어 있어야 합니다(Dart SDK 3.14 이상).

```bash
flutter pub get
flutter run      # 안드로이드 에뮬레이터에서 확인
flutter test     # 단위·위젯 테스트
```

## 구조

```
lib/
  main.dart                 앱 시작, 전체 데이터를 가진 맨 위 위젯
  models.dart               Category, Entry, AppData + JSON 변환
  default_categories.dart   기본 카테고리 9개
  budget_calc.dart          기간·남은 돈·예산·후회 계산 (화면 코드 없음)
  storage.dart              shared_preferences 저장/불러오기
  screens/                  첫 실행, 홈, 입력, 내역, 설정, 한도, 카테고리 관리
test/
  budget_calc_test.dart     계산 규칙 단위 테스트
  storage_test.dart         저장 → 불러오기 왕복 테스트
  widget_test.dart          화면 동작 테스트
```

- 상태 처리: `StatefulWidget` + `setState`만 사용
- 저장: `shared_preferences`에 전체 데이터를 JSON 문자열 하나로 저장
- 계산은 화면과 분리한 함수로 만들고, 테스트를 먼저 쓴 뒤 구현

## 발표 자료

- 중간발표: [`docs/midterm`](docs/midterm) — 장표 1장(`slide.png`)과 대본
- 기말발표: [`docs/final`](docs/final) — 장표 5장(`final_presentation.pptx`, 5장에 약 33초 시연 영상 포함)과 대본

`docs/` 폴더는 앱 빌드에 들어가지 않아서, 클론해서 실행할 때 영향이 없습니다.

## AI와 함께 만든 방식

[`CLAUDE.md`](CLAUDE.md)에 앱 범위, 계산 규칙, 작업 규칙(한 단계씩, 계산은 테스트부터, 완료는 실제 실행 결과로)을 적어 두고 Claude Code와 단계별로 진행했습니다.
