import '../models/user.dart';

class AppSession {
  AppSession._();

  static final AppSession instance = AppSession._();

  User? currentUser;

  bool get isLoggedIn => currentUser != null;

  void setUser(User user) {
    currentUser = user;
  }

  void clear() {
    currentUser = null;
  }
}
