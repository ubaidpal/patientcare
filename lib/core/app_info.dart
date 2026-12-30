class AppInfo {
  static const version = '1.1.1';
  static const developer = 'Ubaid Ullah kareem Pal';
  static const contact = 'ubaidullahpal@gmail.com';

  static int get year => DateTime.now().year;

  static String copyrightLine() => 'All copy Right Reserved © $year';
}
