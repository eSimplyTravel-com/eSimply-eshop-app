import "package:esim_open_source/domain/data/response/bundles/bundle_response_model.dart";
import "package:esim_open_source/presentation/router.dart";
import "package:esim_open_source/presentation/setup_bottom_sheet_ui.dart";
import "package:esim_open_source/presentation/shared/in_app_redirection_heper.dart";
import "package:esim_open_source/presentation/views/pre_sign_in/continue_with_email_view/continue_with_email_view.dart";
import "package:flutter/cupertino.dart";
import "package:flutter_test/flutter_test.dart";

void main() {
  testWidgets("email login keeps the selected plan for both argument types",
      (WidgetTester tester) async {
    await tester.pumpWidget(const SizedBox());
    final BuildContext context = tester.element(find.byType(SizedBox));
    final InAppRedirection purchase = InAppRedirection.purchase(
      PurchaseBundleBottomSheetArgs(
        null,
        null,
        BundleResponseModel(bundleCode: "partner-plan"),
      ),
    );
    for (final Object args in <Object>[
      purchase,
      ContinueWithEmailViewArgs(redirection: purchase),
    ]) {
      final CupertinoPageRoute<dynamic> route = generateRoute(
        RouteSettings(name: ContinueWithEmailView.routeName, arguments: args),
      ) as CupertinoPageRoute<dynamic>;
      final ContinueWithEmailView view =
          route.builder(context) as ContinueWithEmailView;
      expect(view.redirection, same(purchase));
    }
  });
}
