# Walking Distance Log

Walking Distance Log is a Flutter app for manually recording walks and working
toward a weekly distance target, which users choose the first time they open the
app. It requires no account and stores walk entries
and the target locally on the device using shared preferences.

The overview shows this week's total distance, moving duration, walk count, goal
percentage and remaining distance, a congratulations message when the target is
met, a daily distance bar chart, and recent walks.
Choose kilometers or miles in Settings; distances are converted for display and
walks and weekly targets remain stored in kilometers on the device.
Light and dark appearances are also available and remembered on this device.
Settings can clear all saved walks and preferences after confirmation.
Android uses a custom green walking launcher icon.
History groups all saved walks into Monday-to-Sunday weeks,
newest first. The Add Walk screen records date, distance, duration, optional
location, and a note; saved walks can be edited or removed from the complete
history. The interface uses a bright
green-and-white palette, larger text, and generous touch targets for readability.
The app opens with a branded splash screen and provides Home, History, and Setting
tabs for quick access to progress, saved walks, and the weekly target.

```powershell
flutter pub get
flutter run -d chrome --web-port=8080
flutter run
flutter build apk --release
flutter analyze
flutter test
```

## Starting a new project here

If this folder is empty, scaffold the app in place:

```powershell
flutter create . --project-name <your_app> --org com.example --platforms=android,web
```

