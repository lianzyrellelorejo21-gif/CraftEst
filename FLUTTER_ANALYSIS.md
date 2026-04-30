# CraftEst Mobile App (Flutter) Analysis Report

## Overview
This report provides a deep analysis of the CraftEst mobile app (Flutter) focusing on Architecture, Code Quality, and Security. Based on the findings, refactoring recommendations are proposed and will be implemented.

---

## 1. Architecture and State Management

### Findings:
- **Riverpod Usage:** The app correctly uses Riverpod (`ProviderScope`, `ConsumerWidget`, `AsyncNotifierProvider`, etc.) for state management and dependency injection. It leverages modern Riverpod paradigms (e.g., `AsyncNotifier` in `cart_provider.dart`).
- **Feature-Based Folder Structure:** The application uses a feature-based folder structure (`features/auth`, `features/products`, `features/cart`, etc.). Within each feature, it separates into `data`, `domain`, and `presentation` layers.
- **Leaky Abstractions:** While the folder structure implies Clean Architecture (Data, Domain, Presentation layers), the actual implementation skips the domain layer in most cases. Repositories (like `ProductRepository` or `CartRepository`) return `Model` classes (e.g., `ProductModel`) directly to the presentation layer (Providers). Ideally, models should be converted to `Entity` classes in the domain layer, and the presentation layer should only interact with use cases or entities. For instance, `LoginUsecase` exists but is completely empty.

### Recommendations:
- **Strengthen Clean Architecture:** Strictly separate Data Models (which map to JSON/DB structures) from Domain Entities (which hold business logic). Repositories should implement interfaces defined in the domain layer and map Models to Entities.
- **Utilize Use Cases:** Introduce Use Case classes in the domain layer for complex logic instead of embedding it directly in the Providers.

---

## 2. Code Quality and Refactoring Opportunities

### Findings:
- **Large UI Widgets:** Some presentation files are extremely long and contain complex widget trees, violating the Single Responsibility Principle.
  - `home_page.dart` has over 400 lines of code. It includes the `HomePage` widget, filtering logic (`_applyFilters`), and several private widget classes (`_BouquetProgressStrip`, `_HeroCustomizeCard`, `_FilterHeader`).
  - `checkout_page.dart` is also quite large, containing form logic, validation, and layout building in one file.
- **Error Handling:** Dio exceptions are caught and parsed into user-friendly messages (e.g., in `auth_service.dart`), which is good practice. However, error display in the UI relies heavily on `ScaffoldMessenger` embedded directly inside try/catch blocks within the UI components.
- **Hardcoded Styles:** While an `AppTheme` and `AppColors` exist, there are still instances of hardcoded magic numbers (padding, spacing) and colors in the widget files.

### Recommendations:
- **Widget Refactoring:** Extract local private widgets (like `_FilterHeader`, `_HeroCustomizeCard`, etc.) into their own dedicated files within the `features/products/presentation/widgets/` folder. This will drastically reduce the size of the Page widgets and make them easier to read and test.
- **Separation of Logic from UI:** Move the filtering and sorting logic in `home_page.dart` (`_applyFilters`) into the Riverpod state (e.g., a `NotifierProvider` that manages the filter state and returns the filtered list).
- **Reusable Form Validation:** Form validation logic is partially scattered. Ensure all validators are centralized in `core/utils/validators.dart`.

---

## 3. Security Enhancements

### Findings:
- **Insecure Token Storage:** The application currently stores the sensitive JWT access and refresh tokens in plain text using `SharedPreferences` (see `flutter_app/lib/core/services/storage_service.dart`). `SharedPreferences` saves data in a plain XML/JSON file on the device, making it vulnerable to extraction, especially on rooted/jailbroken devices.
- **Network Security:** The app uses `dotenv` to load API keys and URLs, which is good for avoiding hardcoded secrets in the source code. However, it relies heavily on HTTP fallback logic which might unintentionally send tokens over insecure connections if fallback URLs are HTTP instead of HTTPS.

### Recommendations:
- **Implement Secure Storage:** Replace `SharedPreferences` with `flutter_secure_storage` for storing the JWT tokens. `flutter_secure_storage` uses the Keychain on iOS and EncryptedSharedPreferences (or Keystore) on Android.
- **Secure Network Communication:** Enforce HTTPS for all API calls in production environments and ensure Certificate Pinning is considered for future scaling.

---

## Conclusion and Next Steps
The CraftEst Flutter app has a solid foundation using modern tools like Riverpod and Dio. To improve maintainability and security, the immediate next steps are:
1. Replace `SharedPreferences` with `flutter_secure_storage` for token storage.
2. Refactor large widgets like `home_page.dart` to improve code readability.
3. Move UI-bound business logic (like product filtering) into Riverpod providers.
