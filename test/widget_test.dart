import 'package:flutter_test/flutter_test.dart';
import 'package:video_box/main.dart';

void main() {
  test('روابط مواقع التوليد صحيحة', () {
    expect(VideoSite.hailuo.url, 'https://hailuoai.video/');
    expect(VideoSite.ltx.url, 'https://ltx.studio/');
  });
}
