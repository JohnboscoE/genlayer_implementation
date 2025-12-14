import 'package:flutter/cupertino.dart';
import 'package:flutter/material.dart';
import 'package:url_launcher/url_launcher.dart';

class MyProfileLink extends StatelessWidget {
  final String xProfileUrl = "https://x.com/Johnboscoamaobi";

  void _launchURL() async {
    Uri url = Uri.parse(xProfileUrl);
    if (await canLaunchUrl(url)) {
      await launchUrl(url, mode: LaunchMode.externalApplication);
    } else {
      throw 'Could not launch $xProfileUrl';
    }
  }

  @override
  Widget build(BuildContext context) {
    return Center(
      child: GestureDetector(
        onTap: _launchURL,
        child: Text(
          "@John",
          style: TextStyle(
              color: Colors.orange,
              decoration: TextDecoration.underline,
              fontSize: 20,
              fontWeight: FontWeight.w500
          ),
        ),
      ),
    );
  }
}
