import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'components/splash_screen.dart';
import 'package:device_preview/device_preview.dart';

void main() {
  runApp(
    DevicePreview(
      enabled: false,
      builder: (context) => const MaterialApp(
        useInheritedMediaQuery: true,
        debugShowCheckedModeBanner: false,
        home: SplashScreen(),
      ),
    ),
  );
}