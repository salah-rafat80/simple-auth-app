# Simple Auth App

A simple Flutter app with two screens, all in English:

- **Login** — email and password with validation and a show/hide password toggle.
- **Create Account** — full name, email, password, and confirm password with validation.

State management uses **Bloc** (`flutter_bloc`). There is no backend yet:
submissions are simulated in `AuthBloc` and always succeed once the form is
valid, which makes it easy to plug in a real API or Firebase later.

## Project structure

```
lib/
  main.dart
  app.dart
  core/
    theme/app_theme.dart
    utils/validators.dart
  features/auth/presentation/
    bloc/        auth_bloc.dart, auth_event.dart, auth_state.dart
    pages/       login_page.dart, sign_up_page.dart
    widgets/     auth_header.dart, auth_text_field.dart
```

## Run

```bash
flutter pub get
flutter run
```

## Test

```bash
flutter analyze
flutter test
```
