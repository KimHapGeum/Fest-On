import 'package:fest_on/api.dart';
import 'package:fest_on/models.dart';
import 'package:fest_on/screens/organizer.dart';
import 'package:fest_on/screens/participant.dart';
import 'package:fest_on/store.dart';
import 'package:material_ui/material_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:latlong2/latlong.dart';

void main() {
  testWidgets('홈 지역 메뉴: 전체 지역과 다른 지역 선택', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    store.login(Role.participant, 'user1', 'pass1234');
    await t.pumpWidget(const MaterialApp(home: HomeScreen()));
    await t.pump();
    expect(find.text('서울'), findsWidgets);
    await t.tap(find.byTooltip('지역'));
    await t.pumpAndSettle();
    await t.tap(find.text('전체 지역').last);
    await t.pumpAndSettle();
    expect(find.text('지역'), findsOneWidget); // 칩 글자가 '지역'으로 바뀜 = 전체
    await t.tap(find.byTooltip('지역'));
    await t.pumpAndSettle();
    await t.tap(find.text('경기').last);
    await t.pumpAndSettle();
    expect(find.text('수원 화성 전통 체험제'), findsWidgets);
    expect(find.text('남산 가을 음악회'), findsNothing);
  });

  testWidgets('행사 등록: 빈 필수 칸으로 커서 이동', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    store.login(Role.organizer, 'org1', 'pass1234');
    await t.pumpWidget(const MaterialApp(home: EventFormScreen()));
    await t.pump();
    await t.enterText(find.widgetWithText(TextField, '축제 제목 *'), '제목');
    await t.tap(find.text('작성 완료'));
    await t.pump();
    final desc = t.widget<TextField>(find.widgetWithText(TextField, '축제 설명 *'));
    expect(desc.focusNode!.hasFocus, isTrue);
    expect(find.text('필수 항목(축제 제목 등)을 입력해주세요'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('행사 등록: 화면 아래에서도 빈 제목 칸으로 스크롤·커서 이동 (BUG-008)', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    store.login(Role.organizer, 'org1', 'pass1234');
    await t.pumpWidget(const MaterialApp(home: EventFormScreen()));
    await t.pump();
    await t.enterText(find.widgetWithText(TextField, '축제 설명 *'), '설명');
    await t.enterText(find.widgetWithText(TextField, '수용 인원 *'), '100');
    final address = find.widgetWithText(TextField, '행사 주소 *');
    await t.ensureVisible(address);
    await t.enterText(address, '서울 중구');
    await t.pumpAndSettle();
    expect(find.widgetWithText(TextField, '축제 제목 *').hitTestable(), findsNothing); // 위로 밀려 안 보임
    await t.tap(find.text('작성 완료'));
    await t.pumpAndSettle();
    final title = find.widgetWithText(TextField, '축제 제목 *');
    expect(t.widget<TextField>(title).focusNode!.hasFocus, isTrue);
    expect(title.hitTestable(), findsOneWidget); // 다시 보임
    await t.pump(const Duration(seconds: 5));
  });

  testWidgets('행사 등록: 수용 인원 누락·총 면수 0 안내와 혼잡도 미확인 (BUG-016, BUG-017)', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    store.login(Role.organizer, 'org1', 'pass1234');
    await t.pumpWidget(const MaterialApp(home: EventFormScreen()));
    await t.pump();
    await t.enterText(find.widgetWithText(TextField, '축제 제목 *'), '제목');
    await t.enterText(find.widgetWithText(TextField, '축제 설명 *'), '설명');
    await t.tap(find.text('작성 완료'));
    await t.pump();
    expect(find.text('수용 인원을 숫자로 입력해 주세요'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
    // 떠 있는 안내 띠가 [작성 완료]를 가려 다음 터치를 가로채지 않게 치운다
    ScaffoldMessenger.of(t.element(find.byType(EventFormScreen))).removeCurrentSnackBar();
    await t.pumpAndSettle();

    await t.enterText(find.widgetWithText(TextField, '수용 인원 *'), '100');
    await t.enterText(find.widgetWithText(TextField, '행사 주소 *'), '서울 중구');
    await t.enterText(find.widgetWithText(TextField, '총 면수'), '0');
    await t.enterText(find.widgetWithText(TextField, '현재 대수'), '10');
    await t.pump();
    expect(find.text('혼잡'), findsNothing);
    expect(find.text('미확인'), findsWidgets);
    await t.tap(find.text('작성 완료'));
    await t.pump();
    expect(find.text('총 면수는 1 이상으로 입력해 주세요.'), findsOneWidget);
    await t.pump(const Duration(seconds: 5));
  });

  test('GPS 좌표에서 가장 가까운 지역 이름 (BUG-025)', () {
    expect(nearestPlace(const LatLng(37.5636, 126.9834)).name, '서울 중구'); // 명동
    final busan = nearestPlace(const LatLng(35.1796, 129.0756));
    expect(busan.region, '부산');
    expect(busan.point, const LatLng(35.1796, 129.0756)); // 좌표는 GPS 값 그대로
    expect(busan.name, '부산 연제구'); // 부산시청
    expect(nearestPlace(const LatLng(35.1588, 129.1604)).name, '부산 해운대구'); // 해운대해수욕장
    expect(nearestPlace(const LatLng(36.3621, 127.3446)).name, '충청 대전 유성구'); // 충남대
    expect(nearestPlace(const LatLng(33.2457, 126.5649)).name, '제주 서귀포시');
    expect(placeTree.values.expand((a) => a).length, 230);
  });

  testWidgets('서버에 닿지 못하면 탭 화면에 네트워크 안내 (BUG-018)', (t) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 2.5;
    store.login(Role.participant, 'user1', 'pass1234');
    await t.pumpWidget(const MaterialApp(home: ParticipantShell()));
    await t.pump();
    expect(find.text(netError), findsNothing);
    offline.value = true;
    await t.pump();
    expect(find.text(netError), findsOneWidget);
    offline.value = false;
  });
}
