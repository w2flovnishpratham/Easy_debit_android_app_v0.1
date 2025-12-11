# Flutter AdMob Integration Demo

A comprehensive Flutter application demonstrating the integration of all Google AdMob ad types including Banner, Interstitial, Rewarded, Rewarded Interstitial, Native Advanced, and App Open ads.

## 📱 Features

- **Banner Ads**: Rectangular ads displayed at the top or bottom of the screen
- **Interstitial Ads**: Full-screen ads shown at natural transition points
- **Rewarded Ads**: Video ads that reward users with in-app currency
- **Rewarded Interstitial Ads**: Full-screen rewarded ads with immersive experience
- **Native Advanced Ads**: Ads that match your app's look and feel
- **App Open Ads**: Ads displayed when users open or return to your app
- **Test Mode**: Easy switching between test and production ads
- **Comprehensive UI**: Individual screens for each ad type with detailed information

## 🚀 Quick Start

### Prerequisites

- Flutter SDK (3.8.0 or higher)
- Android Studio or VS Code with Flutter extensions
- Android device or emulator (API level 23+)
- Google AdMob account

### Installation

1. **Clone the repository**
   ```bash
   git clone <repository-url>
   cd flutter_ad
   ```

2. **Install dependencies**
   ```bash
   flutter pub get
   ```

3. **Configure AdMob (See detailed setup below)**

4. **Run the app**
   ```bash
   flutter run
   ```

## 🔧 Google AdMob Setup Guide

### Step 1: Create Google AdMob Account

1. Go to [Google AdMob](https://admob.google.com/)
2. Sign in with your Google account
3. Click "Get Started" and follow the setup process

### Step 2: Create an App in AdMob

1. In the AdMob console, click "Apps" in the left sidebar
2. Click "Add App"
3. Choose "Android" as the platform
4. Select "No" for "Is your app listed on a supported app store?"
5. Enter your app name (e.g., "Flutter Ad Demo")
6. Click "Add App"
7. **Copy the App ID** - it looks like: `ca-app-pub-XXXXXXXXXXXXXXXX~XXXXXXXXXX`

### Step 3: Create Ad Units

For each ad type, create an ad unit:

1. In your app dashboard, click "Ad units"
2. Click "Add ad unit"
3. Select the ad format:

#### Banner Ad Unit
- Select "Banner"
- Enter ad unit name: "Banner Ad"
- Click "Create ad unit"
- **Copy the Ad unit ID**

#### Interstitial Ad Unit
- Select "Interstitial"
- Enter ad unit name: "Interstitial Ad"
- Click "Create ad unit"
- **Copy the Ad unit ID**

#### Rewarded Ad Unit
- Select "Rewarded"
- Enter ad unit name: "Rewarded Ad"
- Set reward amount (e.g., 10 coins)
- Click "Create ad unit"
- **Copy the Ad unit ID**

#### Rewarded Interstitial Ad Unit
- Select "Rewarded interstitial"
- Enter ad unit name: "Rewarded Interstitial Ad"
- Set reward amount (e.g., 5 gems)
- Click "Create ad unit"
- **Copy the Ad unit ID**

#### Native Advanced Ad Unit
- Select "Native advanced"
- Enter ad unit name: "Native Advanced Ad"
- Click "Create ad unit"
- **Copy the Ad unit ID**

#### App Open Ad Unit
- Select "App open"
- Enter ad unit name: "App Open Ad"
- Select orientation: "Portrait"
- Click "Create ad unit"
- **Copy the Ad unit ID**

## 🔑 Configuring Ad IDs in the Project

### Step 1: Update AdMob Service

Open `lib/services/admob_service.dart` and replace the production ad unit IDs:

```dart
class AdMobService {
  // Production Ad Unit IDs - REPLACE THESE WITH YOUR IDs
  static const String _bannerAdUnitId = 'YOUR_BANNER_AD_UNIT_ID';
  static const String _interstitialAdUnitId = 'YOUR_INTERSTITIAL_AD_UNIT_ID';
  static const String _rewardedAdUnitId = 'YOUR_REWARDED_AD_UNIT_ID';
  static const String _rewardedInterstitialAdUnitId = 'YOUR_REWARDED_INTERSTITIAL_AD_UNIT_ID';
  static const String _nativeAdvancedAdUnitId = 'YOUR_NATIVE_ADVANCED_AD_UNIT_ID';
  static const String _appOpenAdUnitId = 'YOUR_APP_OPEN_AD_UNIT_ID';

  // Set to false for production ads
  static const bool _useTestAds = true; // Change to false when ready for production
}
```

### Step 2: Update Android Configuration

Open `android/app/src/main/AndroidManifest.xml` and replace the App ID:

```xml
<!-- AdMob App ID - REPLACE WITH YOUR APP ID -->
<meta-data
    android:name="com.google.android.gms.ads.APPLICATION_ID"
    android:value="YOUR_ADMOB_APP_ID"/>
```

### Step 3: Update iOS Configuration

Open `ios/Runner/Info.plist` and replace the App ID:

```xml
<key>GADApplicationIdentifier</key>
<string>YOUR_ADMOB_APP_ID</string>
```

## 🧪 Testing vs Production

### Test Mode (Default)
- The app is configured to use test ads by default
- Test ads are safe to click and won't affect your AdMob account
- No real revenue is generated

### Production Mode
1. In `lib/services/admob_service.dart`, change:
   ```dart
   static const bool _useTestAds = false;
   ```
2. Ensure all your production ad unit IDs are correctly configured
3. Build and deploy your app

## 📱 Building the APK

### Debug APK
```bash
flutter build apk --debug
```

### Release APK
```bash
flutter build apk --release
```

The APK will be generated at: `build/app/outputs/flutter-apk/app-release.apk`

## 📋 Project Structure

```
lib/
├── main.dart                 # App entry point
├── services/
│   └── admob_service.dart   # AdMob service with all ad implementations
└── screens/
    ├── home_screen.dart              # Main navigation screen
    ├── banner_ad_screen.dart         # Banner ad demo
    ├── interstitial_ad_screen.dart   # Interstitial ad demo
    ├── rewarded_ad_screen.dart       # Rewarded ad demo
    ├── rewarded_interstitial_ad_screen.dart # Rewarded interstitial demo
    ├── native_ad_screen.dart         # Native ad demo
    └── app_open_ad_screen.dart       # App open ad demo
```

## 🎯 How to Use Each Ad Type

### Banner Ads
- Navigate to "Banner Ad" from the home screen
- The banner ad appears at the bottom of the screen
- Scroll through the content to see how it integrates

### Interstitial Ads
- Navigate to "Interstitial Ad" from the home screen
- Tap "Show Interstitial Ad" to display a full-screen ad
- The ad loads automatically in the background

### Rewarded Ads
- Navigate to "Rewarded Ad" from the home screen
- Tap "Watch Ad for Coins" to view a rewarded video
- Earn coins after watching the complete ad

### Rewarded Interstitial Ads
- Navigate to "Rewarded Interstitial" from the home screen
- Tap "Watch Full-Screen Ad for Gems" to view the ad
- Earn gems after watching the complete ad

### Native Advanced Ads
- Navigate to "Native Ad" from the home screen
- See how the ad blends with your app content
- The ad uses a medium template with custom styling

### App Open Ads
- Navigate to "App Open Ad" from the home screen
- Minimize the app and reopen it to see the ad
- Or tap "Show App Open Ad Manually" for immediate testing

## ⚠️ Important Notes

1. **Test Ads**: Always test with test ads during development
2. **Ad Loading**: Ads may take a few seconds to load
3. **Internet Connection**: Ads require an active internet connection
4. **Minimum SDK**: Android API level 23+ is required for AdMob
5. **App Store Compliance**: Ensure your app complies with Google Play policies

## 🐛 Troubleshooting

### Common Issues

1. **Ads not loading**
   - Check internet connection
   - Verify ad unit IDs are correct
   - Ensure you're using test ads during development

2. **Build errors**
   - Run `flutter clean` and `flutter pub get`
   - Check Android SDK and NDK versions

3. **AdMob account issues**
   - Ensure your AdMob account is approved
   - Check if your app is approved for ads

### Error Messages

- `MissingPluginException`: AdMob plugin doesn't work on desktop platforms
- `Ad failed to load`: Check internet connection and ad unit IDs
- `Manifest merger failed`: Update minSdkVersion to 23 in build.gradle

## 📚 Additional Resources

### Google AdMob Documentation
- [AdMob Flutter Plugin](https://pub.dev/packages/google_mobile_ads)
- [AdMob Flutter Guide](https://developers.google.com/admob/flutter)
- [AdMob Policies](https://support.google.com/admob/answer/6128543)

### Flutter Resources
- [Flutter Documentation](https://docs.flutter.dev/)
- [Flutter Cookbook](https://docs.flutter.dev/cookbook)

## 🔄 Switching Between Test and Production Ads

### Current Configuration
The project is currently configured with:
- **App ID**: `ca-app-pub-6632930588387787~5487034857`
- **Test Mode**: Enabled (safe for development)

### Your Ad Unit IDs (Replace These)
```dart
// In lib/services/admob_service.dart
static const String _bannerAdUnitId = 'ca-app-pub-6632930588387787/6877790535';
static const String _interstitialAdUnitId = 'ca-app-pub-6632930588387787/9420193397';
static const String _rewardedAdUnitId = 'ca-app-pub-6632930588387787/7201208253';
static const String _rewardedInterstitialAdUnitId = 'ca-app-pub-6632930588387787/9827371593';
static const String _nativeAdvancedAdUnitId = 'ca-app-pub-6632930588387787/1854610287';
static const String _appOpenAdUnitId = 'ca-app-pub-6632930588387787/9541528614';
```

**⚠️ Important**: Replace these with your own AdMob IDs before publishing!

## 📄 License

This project is for educational purposes. Please ensure compliance with Google AdMob policies when using in production.

## 🤝 Contributing

Feel free to submit issues and enhancement requests!

## 📞 Support

For AdMob-specific issues, refer to the [Google AdMob documentation](https://developers.google.com/admob/flutter).

---

**Happy Coding! 🚀**
