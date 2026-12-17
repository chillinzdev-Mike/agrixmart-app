/// Point this at your live site. The app talks ONLY to the PHP API, never to MySQL directly.
class AppConfig {
  static const String siteUrl = 'https://agrixmart.runasp.net'; // same as SITE_URL in config/config.php
  static const String apiBase = '$siteUrl/api/index.php';
}
