# Take your meds
An app that aim to help people to take their medicine.

This is a free open source project. You are welcome to contribute and make pull request.

I'm (@Jeydolen) not really experienced with github open source projects so I won't be mad if you tell me how to do things better.

## Features
Take your meds currently provide:
* Addition of medication (could be anything actually even water) with custom notes, supporting decimal doses.
* Mood tracker (you can view it day per day in your expanded summary).
* Notifications system to be reminded to take medication — reminders keep firing even with the app closed, thanks to native scheduling (including an autostart entry on Linux).
* Export and share of data in JSON and CSV, including from desktop applications (Windows & Linux).
* Material 3 user interface with medication color coding.

## Supported platforms
* Android (min SDK 19 via Flutter tooling; builds target the current supported API level)
* Windows
* Linux

Ios and MacOs are not tested

## Screenshots
| | |
|---|---|
| ![Home](assets/screenshots/home.png) | ![Add medication](assets/screenshots/add_med.png) |
| ![Medication list](assets/screenshots/med_list.png) | ![Med taken](assets/screenshots/took_med.png) |
| ![Add reminder](assets/screenshots/add_reminder.png) | ![Reminder page](assets/screenshots/reminder_page.png) |
| ![Summary](assets/screenshots/summary.png) | ![Expanded summary](assets/screenshots/expanded_summary.png) |
| ![Summary details edit](assets/screenshots/summary_details_edit.png) | ![Graphs](assets/screenshots/graph.png) |
| ![Misc](assets/screenshots/misc_page.png) | |

## Getting started
```bash
flutter pub get
flutter analyze   # static analysis (0 errors/warnings expected)
flutter test      # run the unit and widget tests
flutter build apk --release  # Android release build (requires a keystore signature, see android/app/build.gradle.kts)
```
