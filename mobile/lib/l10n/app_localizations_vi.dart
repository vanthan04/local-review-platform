// ignore: unused_import
import 'package:intl/intl.dart' as intl;

import 'app_localizations.dart';

// ignore_for_file: type=lint

/// The translations for Vietnamese (`vi`).
class AppLocalizationsVi extends AppLocalizations {
  AppLocalizationsVi([String locale = 'vi']) : super(locale);

  @override
  String get appTitle => 'Local Review Map';

  @override
  String get navExplore => 'Khám phá';

  @override
  String get navSaved => 'Đã lưu';

  @override
  String get navContribute => 'Đóng góp';

  @override
  String get navProfile => 'Cá nhân';

  @override
  String get explorePlaceholder => 'Bản đồ địa điểm sẽ xuất hiện ở đây.';

  @override
  String get savedPlaceholder => 'Các địa điểm bạn lưu sẽ xuất hiện ở đây.';

  @override
  String get contributePlaceholder => 'Bạn sẽ thêm địa điểm mới từ đây.';

  @override
  String get login => 'Đăng nhập';

  @override
  String get logout => 'Đăng xuất';

  @override
  String get createAccount => 'Tạo tài khoản';

  @override
  String get forgotPassword => 'Quên mật khẩu?';

  @override
  String get backToExplore => 'Về trang khám phá';

  @override
  String get email => 'Email';

  @override
  String get password => 'Mật khẩu';

  @override
  String get newPassword => 'Mật khẩu mới';

  @override
  String get showPassword => 'Hiện mật khẩu';

  @override
  String get hidePassword => 'Ẩn mật khẩu';

  @override
  String get displayName => 'Tên hiển thị';

  @override
  String get username => 'Tên người dùng';

  @override
  String get usernameHelp => '3–30 ký tự: chữ không dấu, số hoặc dấu gạch dưới';

  @override
  String get bio => 'Giới thiệu';

  @override
  String get resetPassword => 'Đặt lại mật khẩu';

  @override
  String get resetIntro => 'Nhập email của bạn để nhận mã đặt lại mật khẩu.';

  @override
  String get sendCode => 'Gửi mã';

  @override
  String resetCodeIntro(String email) {
    return 'Nếu $email có tài khoản, bạn sẽ nhận được mã trong vài phút. Hãy sao chép mã từ email vào đây.';
  }

  @override
  String get resetCode => 'Mã đặt lại';

  @override
  String get changePassword => 'Đổi mật khẩu';

  @override
  String get useAnotherEmail => 'Gửi lại hoặc dùng email khác';

  @override
  String get passwordChanged => 'Đã đổi mật khẩu. Hãy đăng nhập lại.';

  @override
  String get editProfile => 'Sửa hồ sơ';

  @override
  String get profileSaved => 'Đã lưu hồ sơ.';

  @override
  String get save => 'Lưu';

  @override
  String get retry => 'Thử lại';

  @override
  String get fieldRequired => 'Không được để trống';

  @override
  String get fieldEmailInvalid => 'Email không hợp lệ';

  @override
  String get fieldPasswordShort => 'Mật khẩu cần ít nhất 8 ký tự';

  @override
  String get fieldUsernameInvalid =>
      'Dùng 3–30 ký tự: chữ không dấu, số hoặc dấu gạch dưới';

  @override
  String get errorNetwork =>
      'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.';

  @override
  String get errorInvalidCredentials => 'Email hoặc mật khẩu không đúng.';

  @override
  String get errorEmailUsed => 'Email này đã có tài khoản.';

  @override
  String get errorUsernameUsed => 'Tên người dùng này đã có người dùng.';

  @override
  String get errorResetCode => 'Mã không đúng hoặc đã hết hạn.';

  @override
  String get errorRateLimited => 'Bạn thử quá nhiều lần. Hãy đợi một phút.';

  @override
  String get errorValidation => 'Thông tin chưa hợp lệ. Hãy kiểm tra lại.';

  @override
  String get errorSessionEnded =>
      'Phiên đăng nhập đã kết thúc. Hãy đăng nhập lại.';

  @override
  String get errorUnexpected => 'Đã có lỗi xảy ra. Hãy thử lại sau.';
}
