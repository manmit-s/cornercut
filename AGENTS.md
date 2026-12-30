# Repository Rules for CornerCut

- **UI Package Rule:** Use only `package:material_ui/material_ui.dart` for Material widgets, icons, and theme types. Never import or mix `package:flutter/material.dart` anywhere in `lib/` or `test/`.
- **Analyzer Cleanliness:** Never suppress analyzer warnings (`// ignore:` or `// ignore_for_file:`). Fix the underlying issue so `flutter analyze` passes cleanly.
- **Process Rules:** Work on one task at a time, write tests first for logic, never edit a test just to make it pass, and report what needs checking on a real Android phone.
