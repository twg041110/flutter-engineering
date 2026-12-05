import 'models.dart';

// 4-4 기본 카테고리 9개 (이름 수정·삭제 불가)
const defaultCategories = [
  Category(id: 'food', name: '식비', isFixed: false),
  Category(id: 'cafe', name: '카페·간식', isFixed: false),
  Category(id: 'transport', name: '교통', isFixed: false),
  Category(id: 'shopping', name: '쇼핑', isFixed: false),
  Category(id: 'hobby', name: '취미', isFixed: false),
  Category(id: 'etc', name: '기타', isFixed: false),
  Category(id: 'rent', name: '월세', isFixed: true),
  Category(id: 'phone', name: '통신', isFixed: true),
  Category(id: 'subscription', name: '구독', isFixed: true),
];
