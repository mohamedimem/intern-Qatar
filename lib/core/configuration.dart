import 'dart:io';

class Configuration {
  static String getBaseUrl() {
    if (Platform.isAndroid) {
      return 'http://10.0.2.2:6064'; // Android emulator
    } else if (Platform.isIOS) {
      return 'http://192.168.1.100:6064'; // iOS simulator - use your Mac's local IP
    } else {
      return 'http://localhost:6064'; // Fallback
    }
  }
}
