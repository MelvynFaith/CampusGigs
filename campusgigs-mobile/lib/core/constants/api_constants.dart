const String baseUrl = String.fromEnvironment(
  'BASE_URL',
  defaultValue: 'http://10.0.2.2:8080',
);

const String apiVersion = '/api/v1';
const String apiBaseUrl = '$baseUrl$apiVersion';

abstract final class ApiConstants {
  static const String auth = '$apiVersion/auth';
  static const String login = '$auth/login';
  static const String register = '$auth/register';
  static const String refresh = '$auth/refresh';
  static const String logout = '$auth/logout';
  static const String me = '$apiVersion/users/me';
  static const String admin = '$apiVersion/admin';
  static const String tasks = '$apiVersion/tasks';
  static const String bids = '$apiVersion/bids';
  static const String contracts = '$apiVersion/contracts';
  static const String disputes = '$apiVersion/disputes';
  static const String profiles = '$apiVersion/profiles';
  static const String wallets = '$apiVersion/wallets';
  static const String notifications = '$apiVersion/notifications';
}
