import 'package:blindnav_care/main.dart';
import 'package:flutter_test/flutter_test.dart';
void main(){
	testWidgets('App starts without crashing',(tester) async{
		await tester.pumpWidget(const BlindNavApp());
		await tester.pump(const Duration(milliseconds:100));
		expect(find.byType(BlindNavApp),findsOneWidget);
	});
}
