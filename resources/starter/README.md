# Recovery starter — Flutter Forms

Use these files **only if you no longer have your working Flutter Forms project**. The main workshop continues from your existing project.

1. Create a Flutter project named `basic_validation` in your IDE, or run `flutter create basic_validation`.
2. Copy [main.dart](main.dart), [inputs_page.dart](inputs_page.dart) and [result_page.dart](result_page.dart) into its `lib/` directory.
3. In the project terminal, run `flutter pub add validators`. This reproduces the **previous** version from the recordings. During the new workshop you remove this package and replace it with the supplied local validator utility.
4. Run the application and check that the four fields and Submit appear.

The starter intentionally retains the old controller-based clearing operation, the old phone validator, an unnecessary counter listener for review, and a missing phone value in ResultPage. You will address these during the workshop.

Use a Flutter SDK supporting the APIs demonstrated in the recorded lessons, including `AutovalidateMode.onUnfocus` and `WidgetStateInputBorder`.

[Return to the codelab](../../index.html)
