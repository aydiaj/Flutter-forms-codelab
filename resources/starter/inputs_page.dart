import 'package:flutter/material.dart';
import 'package:basic_validation/result_page.dart';
import 'package:validators/validators.dart' as validators;

class InputsPage extends StatefulWidget {
  const InputsPage({super.key});

  @override
  State<InputsPage> createState() => _InputsPageState();
}

class _InputsPageState extends State<InputsPage> {
  final nameCtrl = TextEditingController();
  final emailCtrl = TextEditingController();
  final commentCtrl = TextEditingController();
  final phoneCtrl = TextEditingController();
  final frmKey = GlobalKey<FormState>();

  // The comment counter already updates through buildCounter.
  // Keep this listener initially for the ownership review in the codelab.
  @override
  void initState() {
    super.initState();
    commentCtrl.addListener(() {
      setState(() {});
    });
  }

  @override
  void dispose() {
    nameCtrl.dispose();
    emailCtrl.dispose();
    commentCtrl.dispose();
    phoneCtrl.dispose();
    super.dispose();
  }

  void clearInputs() {
    nameCtrl.clear();
    emailCtrl.clear();
    commentCtrl.clear();
    phoneCtrl.clear();
  }

  @override
  Widget build(BuildContext context) {
    final screenWidth = MediaQuery.of(context).size.width;
    return GestureDetector(
      onTap: () => FocusManager.instance.primaryFocus?.unfocus(),
      child: Scaffold(
        appBar: AppBar(title: const Text('Flutter Forms')),
        body: Align(
          alignment: Alignment.topCenter,
          child: SizedBox(
            width: screenWidth * 0.9,
            child: SingleChildScrollView(
              child: Form(
                key: frmKey,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    const SizedBox(height: 20),
                    CustomTextFormField(
                      label: 'Name',
                      controller: nameCtrl,
                      validator: (text) {
                        if (text == null || text.isEmpty) {
                          return 'Enter a name';
                        }
                        if (!RegExp(
                          r'^\p{L}+(?: \p{L}+)*$',
                          unicode: true,
                        ).hasMatch(text)) {
                          return 'Enter a valid name';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    CustomTextFormField(
                      label: 'Email',
                      controller: emailCtrl,
                      keyboardType: TextInputType.emailAddress,
                      validator: (text) {
                        if (text == null || text.isEmpty) {
                          return 'Enter your email';
                        }
                        if (!validators.isEmail(text)) {
                          return 'Enter a valid email';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    CustomTextFormField(
                      label: 'Phone Number',
                      controller: phoneCtrl,
                      keyboardType: TextInputType.phone,
                      validator: (text) {
                        if (text == null || text.isEmpty) {
                          return 'Enter your phone';
                        }
                        if (!validators.isNumeric(text)) {
                          return 'Enter a valid phone';
                        }
                        return null;
                      },
                    ),
                    const SizedBox(height: 10),
                    CustomTextFormField(
                      label: 'What do you think...?',
                      lines: 5,
                      maxLength: 250,
                      controller: commentCtrl,
                    ),
                    const SizedBox(height: 10),
                    ElevatedButton(
                      onPressed: () {
                        if (frmKey.currentState!.validate()) {
                          final name = nameCtrl.text;
                          final email = emailCtrl.text;
                          final comment = commentCtrl.text;
                          Navigator.push(
                            context,
                            MaterialPageRoute(
                              builder: (context) => ResultPage(
                                name: name,
                                email: email,
                                comment: comment,
                                phone: '',
                              ),
                            ),
                          );
                          clearInputs();
                        }
                      },
                      child: const Text('Submit'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

class CustomTextFormField extends StatelessWidget {
  final String label;
  final int lines;
  final TextEditingController? controller;
  final FormFieldValidator<String>? validator;
  final ValueChanged<String>? onChanged;
  final TextInputType? keyboardType;
  final int? maxLength;

  const CustomTextFormField({
    super.key,
    required this.label,
    this.lines = 1,
    this.controller,
    this.validator,
    this.maxLength,
    this.onChanged,
    this.keyboardType = TextInputType.text,
  });

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      validator: validator,
      maxLength: maxLength,
      onChanged: onChanged,
      buildCounter: maxLength == null
          ? null
          : (
              context, {
              required currentLength,
              required isFocused,
              required maxLength,
            }) {
              return Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  SizedBox(
                    width: 16,
                    height: 16,
                    child: CircularProgressIndicator(
                      value: currentLength / maxLength!,
                      strokeWidth: 2.5,
                      backgroundColor: Colors.grey.shade300,
                    ),
                  ),
                  const SizedBox(width: 8),
                  Text(
                    '$currentLength/$maxLength',
                    style: TextStyle(
                      fontSize: 12,
                      color: Colors.grey.shade700,
                    ),
                  ),
                ],
              );
            },
      autovalidateMode: AutovalidateMode.onUnfocus,
      keyboardType: keyboardType,
      decoration: InputDecoration(
        filled: true,
        fillColor: Colors.grey.shade200,
        alignLabelWithHint: true,
        border: WidgetStateInputBorder.resolveWith((state) {
          if (state.contains(WidgetState.focused)) {
            return OutlineInputBorder(
              borderSide: BorderSide(
                color: Colors.grey.shade400,
                width: 1.5,
              ),
            );
          }
          return const OutlineInputBorder(borderSide: BorderSide.none);
        }),
        labelText: label,
      ),
      minLines: lines,
      maxLines: lines > 1 ? lines * 2 : 1,
    );
  }
}
