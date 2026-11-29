# hot reload
in terminal shift+R
# stop running
q
# hostel_finder_frontend
# in Android Studio
1. Connect your phone:
Go to Settings >
About Phone > tap Build Number 7 times - Developer options will be on

Then Settings > System > Developer Options > 
Enable USB DebuggingConnect phone to laptop with USB cableOn phone allow Allow USB 
Debugging?

2. In Android Studio (top bar)
   You see Add Configuration... - click it > 
   click + > select FlutterOr just select your phone name.

3. Run these 2 commands first
      Open Terminal at bottom in Android Studio and run:
   flutter pub get
   flutter run

4. to build apk
   flutter build apk --debug
       or
    flutter build apk --release
   build\app\outputs\flutter-apk\app-release.apk

5. to remove prev apk
    flutter clean
# ip's
how to check -> ipconfig -> ipv4 address

api_service.dart
edit_hostel_screen.dart
provider_screen.dart
provider_auth_screen.dart  (line 34)


check backend running on phone -< http://10.132.98.135:5000
# in Visual Studio
1. Trust the folder
On top bar, click Manage > Trust > Click Yes, I trust the authors
If you don't see, close VS Code and open again, it will ask "Do you trust this folder?" > Click Yes.

2. Connect your phone
Same as before - enable USB Debugging on your Tecno phone and connect with USB cable. On phone, Allow debugging.
3. Run in VS CodePress Ctrl + J to open Terminal at bottomOr go to View > Terminal
   flutter pub get
   flutter run

   If it says device not found:
At bottom-right corner in VS Code, click where it says No Device and select your phone.



# screen 
edit_hostel_screen -> edit page
filter_detail_screen -> show the detail of selected hostel
filter_hostel_screen  -> hostel shown on base of filters
home_screen -> this is the first page shown
user screen -> more complete version of home_screen
# main.dart land to user_screen
provider_auth_screen ->   owner login/signup
provider_dashboard ->  owner dashboard
provider_screen -> add hostel
search_screen -> search by applying filters

