# Advanced Flutter Forms

**SICT235 · Mobile Applications Development Using Flutter**  
Programming & Databases · Level 2 (PDB2) · UNRWA Gaza Training Centre · 2026–2027

## Start the codelab

Open [the interactive codelab](index.html) to follow the guided workshop. If you are viewing the repository on GitHub, use its GitHub Pages website when available, or download the repository as a ZIP and open `index.html` locally in your browser.

This 120-minute workshop continues the Flutter Forms application built in the three recorded lessons. Keep working in your existing `basic_validation` project. Follow the modifications in order; run the app and verify each checkpoint before proceeding.

## Before the workshop

Review the following lessons as needed:

1. [Reading User Inputs](https://www.youtube.com/watch?v=N7RYVT-MkOE)
2. [Forms and Validation](https://www.youtube.com/watch?v=Rojl0tK0eKk)
3. [Improving Form UX](https://www.youtube.com/watch?v=4ZsQuoRRR1I)

Have a working Flutter project containing `InputsPage`, `ResultPage` and the reusable `CustomTextFormField` widget. If you need a recovery copy, use the [starter files](resources/starter/index.html).

## Learning outcomes

By the end of the workshop, you will be able to:

- Explain why controllers and a form key need a stable lifetime.
- Distinguish validation, data collection and resetting in `FormState`.
- Preserve a submitted data snapshot independently of the form.
- Distinguish keyboard types, input formatters and validators.
- Use the provided local [Validator utility](resources/validator.dart) without adding an external validation package.
- Register a non-text input in a form using `FormField<T>`.
- Apply separation of concerns, delegation, composition and code reusability in a real Flutter application.

## Workshop route

| Stage | Time |
| --- | ---: |
| Recap and starting checkpoint | 12 min |
| State, controllers and key ownership | 8 min |
| Form operations: reset and save | 25 min |
| Input constraints and keyboard UX | 20 min |
| Reusable validation utility | 15 min |
| Registering a checkbox as a form field | 30 min |
| Integration tests and reflection | 10 min |

The optional Flutter Hooks comparison is a reference for further learning. It is not required for the main implementation.

## Work and verify

Do not replace the whole application with a final solution. Work incrementally:

1. Locate the file, class and widget specified in each stage.
2. Apply the stated code change.
3. Run the Flutter application on your device.
4. Perform the verification tests and answer the discussion question.
5. Mark the stage complete in the codelab.

Codelab progress is stored locally in your browser. The website's practice illustrations and simulations are learning aids; run your Flutter application to verify actual behavior. No personal information is required for practice.

