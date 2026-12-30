# Build and test status

Checked on macOS with Xcode and Flutter on 12 December 2026:

- Python backend source: `py_compile` passed after the shared-knowledge and Nemotron updates.
- Flutter analyzer: completed with no errors; it reported 26 informational deprecation notices.
- iOS Simulator: Xcode build completed and MANDY launched on the iPhone 18 Pro simulator.
- Shared knowledge: verified through the live backend using a temporary account; both shared records were visible and that account had no personal memories.
- Nemotron inference: configured but not called because the NVIDIA API key has not been added yet.
- Android build, App Store signing, and physical-device testing have not been completed.

Do not treat this package as store-ready until the release checklist is completed.
