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
  String get search => 'Tìm địa điểm';

  @override
  String get clearSearch => 'Xóa nội dung tìm';

  @override
  String get showList => 'Xem danh sách';

  @override
  String get showMap => 'Xem bản đồ';

  @override
  String get allCategories => 'Tất cả';

  @override
  String get filters => 'Bộ lọc';

  @override
  String filtersActive(int count) {
    return 'Bộ lọc, đang dùng $count';
  }

  @override
  String get sortBy => 'Sắp xếp danh sách';

  @override
  String get sortNearest => 'Gần nhất';

  @override
  String get sortNewest => 'Mới nhất';

  @override
  String get distance => 'Khoảng cách trong danh sách';

  @override
  String get anyDistance => 'Mọi nơi';

  @override
  String withinKm(int km) {
    return '$km km';
  }

  @override
  String get minRating => 'Đánh giá';

  @override
  String get anyRating => 'Tất cả';

  @override
  String ratingFrom(int stars) {
    return 'Từ $stars ★';
  }

  @override
  String get clearFilters => 'Xóa bộ lọc';

  @override
  String get applyFilters => 'Áp dụng';

  @override
  String get distanceFromMap => 'Khoảng cách tính từ giữa bản đồ.';

  @override
  String distanceKm(double km) {
    final intl.NumberFormat kmNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String kmString = kmNumberFormat.format(km);

    return '$kmString km';
  }

  @override
  String distanceM(int meters) {
    return '$meters m';
  }

  @override
  String get listEmpty =>
      'Không tìm thấy địa điểm nào. Hãy thử từ khác, bớt bộ lọc hoặc thêm địa điểm còn thiếu.';

  @override
  String get mapNoMatch => 'Không có địa điểm phù hợp ở khu vực này.';

  @override
  String get placeDetails => 'Chi tiết';

  @override
  String get viewDetails => 'Xem chi tiết';

  @override
  String get viewOnMap => 'Xem trên bản đồ';

  @override
  String get openMapApp => 'Mở bằng ứng dụng bản đồ';

  @override
  String get noMapApp => 'Không mở được ứng dụng bản đồ nào.';

  @override
  String get sharePlace => 'Chia sẻ địa điểm';

  @override
  String get introSkip => 'Bỏ qua';

  @override
  String get introNext => 'Tiếp';

  @override
  String get introStart => 'Bắt đầu';

  @override
  String introPage(int page, int total) {
    return 'Trang $page trên $total';
  }

  @override
  String get introExploreTitle => 'Khám phá quanh bạn';

  @override
  String get introExplore =>
      'Tìm quán ăn, quán cà phê và địa điểm công cộng trên bản đồ, không cần tài khoản. Ứng dụng chỉ hỏi vị trí khi bạn bấm nút định vị trên bản đồ.';

  @override
  String get introReviewTitle => 'Đánh giá từ cộng đồng';

  @override
  String get introReview =>
      'Xem mọi người nhận xét gì, lưu nơi bạn thích và chia sẻ trải nghiệm của mình.';

  @override
  String get introContributeTitle => 'Thêm nơi còn thiếu';

  @override
  String get introContribute =>
      'Biết một nơi hay mà bản đồ chưa có? Hãy thêm vào. Địa điểm mới được kiểm duyệt trước khi mọi người nhìn thấy.';

  @override
  String get errorNotFound => 'Nội dung này không còn nữa.';

  @override
  String photoOf(int number, int total) {
    return 'Ảnh $number trên $total';
  }

  @override
  String get mapZoomIn => 'Phóng to bản đồ để xem địa điểm.';

  @override
  String get mapTruncated =>
      'Khu vực này có nhiều địa điểm. Phóng to để xem thêm.';

  @override
  String get mapEmpty => 'Chưa có địa điểm nào ở khu vực này.';

  @override
  String get myLocation => 'Vị trí của tôi';

  @override
  String get locationDenied =>
      'Bạn chưa cho phép dùng vị trí. Bạn vẫn có thể tự di chuyển bản đồ.';

  @override
  String get locationDeniedForever =>
      'Hãy cho phép dùng vị trí trong phần cài đặt.';

  @override
  String get locationTurnedOff => 'Thiết bị đang tắt định vị.';

  @override
  String get locationNotFound => 'Chưa xác định được vị trí. Hãy thử lại.';

  @override
  String get openSettings => 'Mở cài đặt';

  @override
  String get close => 'Đóng';

  @override
  String get noReviews => 'Chưa có đánh giá';

  @override
  String rating(double average, int count) {
    final intl.NumberFormat averageNumberFormat =
        intl.NumberFormat.decimalPatternDigits(
          locale: localeName,
          decimalDigits: 1,
        );
    final String averageString = averageNumberFormat.format(average);

    return '★ $averageString ($count đánh giá)';
  }

  @override
  String get reviews => 'Đánh giá';

  @override
  String get reviewsEmpty => 'Chưa có đánh giá nào.';

  @override
  String get sortHighest => 'Điểm cao';

  @override
  String get sortLowest => 'Điểm thấp';

  @override
  String stars(int count) {
    return '$count sao';
  }

  @override
  String reviewDate(DateTime date) {
    final intl.DateFormat dateDateFormat = intl.DateFormat.yMd(localeName);
    final String dateString = dateDateFormat.format(date);

    return '$dateString';
  }

  @override
  String get writeReview => 'Viết đánh giá';

  @override
  String get editReview => 'Sửa đánh giá';

  @override
  String get submitReview => 'Gửi đánh giá';

  @override
  String get reviewContent => 'Nhận xét (không bắt buộc)';

  @override
  String get ratingRequired => 'Hãy chọn số sao';

  @override
  String get reviewSaved => 'Đã lưu đánh giá.';

  @override
  String get myReview => 'Đánh giá của bạn';

  @override
  String get reviewHidden =>
      'Đánh giá này không còn hiển thị, chỉ bạn nhìn thấy.';

  @override
  String get reviewOwnPlace => 'Bạn không thể đánh giá địa điểm do mình thêm.';

  @override
  String get reviewBlocked =>
      'Bạn không thể viết đánh giá mới cho địa điểm này.';

  @override
  String get deleteReview => 'Xóa đánh giá';

  @override
  String get deleteReviewTitle => 'Xóa đánh giá này?';

  @override
  String get deleteReviewMessage =>
      'Đánh giá và ảnh đính kèm sẽ bị xóa. Bạn không thể hoàn tác.';

  @override
  String get keepReview => 'Giữ lại';

  @override
  String get reviewDeleted => 'Đã xóa đánh giá.';

  @override
  String get errorReviewExists =>
      'Bạn đã đánh giá địa điểm này rồi. Gửi lại để thay nội dung cũ.';

  @override
  String get pickLocation => 'Chọn vị trí';

  @override
  String get pickLocationHelp =>
      'Di chuyển bản đồ để ghim nằm đúng lối vào địa điểm.';

  @override
  String get usePosition => 'Dùng vị trí này';

  @override
  String get pinTooFar => 'Hãy đặt ghim chính xác hơn rồi chọn lại.';

  @override
  String get pickOnMap => 'Chọn vị trí trên bản đồ';

  @override
  String get changePosition => 'Đổi vị trí';

  @override
  String positionChosen(String latitude, String longitude) {
    return 'Đã chọn: $latitude, $longitude';
  }

  @override
  String get positionRequired => 'Hãy chọn vị trí trên bản đồ';

  @override
  String get savedPlaceholder => 'Các địa điểm bạn lưu sẽ xuất hiện ở đây.';

  @override
  String get explorePlaces => 'Tìm địa điểm để lưu';

  @override
  String get savePlace => 'Lưu địa điểm';

  @override
  String get unsavePlace => 'Bỏ lưu';

  @override
  String get myPlaces => 'Địa điểm';

  @override
  String get myReviewsEmpty => 'Bạn chưa viết đánh giá nào.';

  @override
  String get statusPending => 'Đang chờ duyệt';

  @override
  String get statusPublished => 'Đã đăng';

  @override
  String get statusRejected => 'Không được duyệt';

  @override
  String get statusArchived => 'Đã ngừng hiển thị';

  @override
  String get placePending => 'Địa điểm này đang chờ duyệt, chỉ bạn nhìn thấy.';

  @override
  String get placeRejected =>
      'Địa điểm này không được duyệt, chỉ bạn nhìn thấy.';

  @override
  String get placeArchived => 'Địa điểm này đã ngừng hiển thị với mọi người.';

  @override
  String get reportPlace => 'Báo cáo địa điểm';

  @override
  String get reportReview => 'Báo cáo đánh giá';

  @override
  String get reportIntro =>
      'Người kiểm duyệt sẽ xem báo cáo của bạn. Người đăng không biết ai đã báo cáo.';

  @override
  String get reportReason => 'Lý do';

  @override
  String get reasonIncorrect => 'Thông tin sai';

  @override
  String get reasonDuplicate => 'Trùng địa điểm khác';

  @override
  String get reasonClosed => 'Đã đóng cửa hoặc không còn';

  @override
  String get reasonInappropriate => 'Nội dung không phù hợp';

  @override
  String get reasonSpam => 'Quảng cáo, spam';

  @override
  String get reasonOther => 'Lý do khác';

  @override
  String get reportDescription => 'Nói rõ hơn';

  @override
  String get sendReport => 'Gửi báo cáo';

  @override
  String get reportSent => 'Đã gửi báo cáo. Cảm ơn bạn.';

  @override
  String get errorReportExists =>
      'Bạn đã báo cáo nội dung này. Báo cáo đang chờ xem xét.';

  @override
  String get suggestEdit => 'Đề xuất sửa';

  @override
  String get suggestIntro =>
      'Sửa những chỗ chưa đúng. Thay đổi chỉ hiện sau khi được duyệt.';

  @override
  String currentValue(String value) {
    return 'Hiện tại: $value';
  }

  @override
  String get suggestNote => 'Ghi chú cho người duyệt (không bắt buộc)';

  @override
  String get sendSuggestion => 'Gửi đề xuất';

  @override
  String get suggestionSent =>
      'Đề xuất của bạn đang chờ duyệt. Cảm ơn bạn đã giúp bản đồ chính xác hơn.';

  @override
  String get errorSuggestionPending =>
      'Đề xuất trước của bạn cho địa điểm này vẫn đang chờ duyệt.';

  @override
  String get errorNoChanges => 'Bạn chưa thay đổi gì.';

  @override
  String get contributeIntro =>
      'Biết một nơi hay mà bản đồ chưa có? Hãy thêm để mọi người cùng khám phá.';

  @override
  String get addPlace => 'Thêm địa điểm';

  @override
  String get placeName => 'Tên địa điểm';

  @override
  String get category => 'Danh mục';

  @override
  String get address => 'Địa chỉ';

  @override
  String get descriptionOptional => 'Mô tả (không bắt buộc)';

  @override
  String get addPhotos => 'Thêm ảnh';

  @override
  String photosHelp(int count) {
    return 'Tối đa $count ảnh. Chỉ dùng ảnh bạn có quyền chia sẻ.';
  }

  @override
  String get photosUploading => 'Đang tải ảnh lên. Hãy đợi một chút.';

  @override
  String get photosFailed =>
      'Có ảnh chưa tải lên được. Hãy thử lại hoặc bỏ ảnh đó.';

  @override
  String get photoRetry => 'Tải lại ảnh';

  @override
  String get photoRemove => 'Bỏ ảnh';

  @override
  String get chooseAvatar => 'Chọn ảnh đại diện mới';

  @override
  String get removeAvatar => 'Xóa ảnh đại diện';

  @override
  String get submitPlace => 'Gửi địa điểm';

  @override
  String get placeSubmittedTitle => 'Đã gửi';

  @override
  String get placeSubmittedEarlier =>
      'Địa điểm đã được gửi từ lần trước và đang chờ duyệt. Những thay đổi bạn làm sau lần gửi đó chưa được lưu.';

  @override
  String placeSubmitted(String name) {
    return '“$name” đang chờ duyệt. Mọi người sẽ thấy địa điểm này sau khi được duyệt.';
  }

  @override
  String get done => 'Xong';

  @override
  String get duplicateTitle => 'Có thể đã có địa điểm này';

  @override
  String get duplicateIntro => 'Gần đó đã có địa điểm tương tự. Bấm để xem:';

  @override
  String distanceMeters(int meters) {
    return 'Cách $meters m';
  }

  @override
  String get duplicateReason => 'Địa điểm của bạn khác thế nào?';

  @override
  String get duplicateCancel => 'Không gửi';

  @override
  String get duplicateContinue => 'Vẫn gửi';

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
  String get fieldPlaceNameShort => 'Tên cần ít nhất 2 ký tự';

  @override
  String get fieldAddressShort => 'Địa chỉ cần ít nhất 5 ký tự';

  @override
  String get fieldReasonShort => 'Hãy viết ít nhất 5 ký tự';

  @override
  String get errorCategory =>
      'Danh mục này không còn dùng được. Hãy chọn danh mục khác.';

  @override
  String get errorPhotoInvalid =>
      'Ảnh phải là JPEG, PNG hoặc WebP và không quá 5 MB.';

  @override
  String get errorPhotoExpired =>
      'Ảnh không còn dùng được. Hãy bỏ ảnh và chọn lại.';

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

  @override
  String get telemetryQuestion =>
      'Cho phép ứng dụng gửi thống kê sử dụng và báo lỗi ẩn danh để cải thiện chất lượng?';

  @override
  String get telemetryDetails => 'Chi tiết';

  @override
  String get telemetryRefuse => 'Không';

  @override
  String get telemetryAllow => 'Đồng ý';

  @override
  String get privacy => 'Quyền riêng tư';

  @override
  String get contactSupport => 'Liên hệ hỗ trợ';

  @override
  String noMailApp(String address) {
    return 'Không mở được ứng dụng email. Hãy viết tới $address.';
  }

  @override
  String get telemetryShare => 'Gửi thống kê sử dụng và báo lỗi';

  @override
  String get telemetryExplanation =>
      'Khi bật, ứng dụng gửi về máy chủ của Local Review Map: thao tác bạn đã làm (ví dụ mở ứng dụng, xem một địa điểm), số kết quả tìm kiếm, loại lỗi và vị trí lỗi trong mã nguồn, phiên bản ứng dụng và hệ điều hành.\n\nDữ liệu gắn với một mã ngẫu nhiên, không gắn với tài khoản của bạn. Ứng dụng không gửi email, nội dung bạn viết, từ khóa tìm kiếm hay vị trí của bạn. Dữ liệu bị xóa sau 180 ngày.\n\nTắt mục này thì ứng dụng ngừng gửi ngay.';

  @override
  String get activity => 'Hoạt động';

  @override
  String get activityEmpty =>
      'Khi địa điểm được duyệt hoặc có đánh giá mới, bạn sẽ thấy ở đây.';

  @override
  String actPlaceApproved(String name) {
    return '“$name” đã được duyệt.';
  }

  @override
  String actPlaceRejected(String name) {
    return '“$name” không được duyệt.';
  }

  @override
  String actPlaceArchived(String name) {
    return '“$name” đã ngừng hiển thị.';
  }

  @override
  String actPlaceRestored(String name) {
    return '“$name” đã hiển thị trở lại.';
  }

  @override
  String actPlaceEdited(String name) {
    return 'Người kiểm duyệt đã sửa “$name”.';
  }

  @override
  String actReviewHidden(String name) {
    return 'Đánh giá của bạn về “$name” đã bị ẩn.';
  }

  @override
  String actReviewRemoved(String name) {
    return 'Đánh giá của bạn về “$name” đã bị gỡ.';
  }

  @override
  String actReviewRestored(String name) {
    return 'Đánh giá của bạn về “$name” đã hiển thị trở lại.';
  }

  @override
  String actSuggestionApproved(String name) {
    return 'Đề xuất sửa “$name” đã được áp dụng.';
  }

  @override
  String actSuggestionRejected(String name) {
    return 'Đề xuất sửa “$name” không được duyệt.';
  }

  @override
  String actReportHandled(String name) {
    return 'Báo cáo của bạn về “$name” đã được xem xét.';
  }

  @override
  String actReviewReceived(String name, int rating) {
    return '“$name” có đánh giá mới: $rating sao.';
  }

  @override
  String get statsSubmitted => 'Địa điểm đã gửi';

  @override
  String get statsPublished => 'Đã đăng';

  @override
  String get statsRejected => 'Không được duyệt';

  @override
  String get statsReviews => 'Đánh giá';

  @override
  String get deleteAccount => 'Xóa tài khoản';

  @override
  String get deleteAccountIntro =>
      'Sẽ bị xóa: email, mật khẩu, tên, ảnh đại diện, phần giới thiệu và các địa điểm đã lưu.\n\nSẽ được giữ lại: địa điểm, đánh giá và ảnh bạn đã đăng, hiển thị là của “Người dùng đã xóa”. Nếu muốn, hãy xóa đánh giá trước.\n\nNhập mật khẩu để tiếp tục.';

  @override
  String get deleteAccountConfirm => 'Xóa tài khoản này?';

  @override
  String get deleteAccountFinal => 'Bạn không thể hoàn tác.';

  @override
  String get keep => 'Giữ lại';

  @override
  String get accountDeleted => 'Đã xóa tài khoản.';

  @override
  String get errorPasswordIncorrect => 'Mật khẩu không đúng.';

  @override
  String get errorPlaceChanged =>
      'Địa điểm đã thay đổi từ lúc bạn mở. Hãy xem lại.';

  @override
  String get errorAlreadyDecided => 'Mục này đã được xử lý.';

  @override
  String get errorForbidden => 'Bạn không có quyền làm việc này.';

  @override
  String get moderation => 'Kiểm duyệt';

  @override
  String get modReports => 'Báo cáo';

  @override
  String get modSuggestions => 'Đề xuất';

  @override
  String get modEmpty => 'Không còn mục nào đang chờ.';

  @override
  String get modReason => 'Lý do';

  @override
  String get modReasonHelp => 'Chỉ người kiểm duyệt nhìn thấy.';

  @override
  String get cancel => 'Hủy';

  @override
  String get confirm => 'Xác nhận';

  @override
  String get modDone => 'Đã xử lý.';

  @override
  String get modApprove => 'Duyệt';

  @override
  String get modReject => 'Từ chối';

  @override
  String get modDismiss => 'Bỏ qua';

  @override
  String get modResolve => 'Đã giải quyết';

  @override
  String get modArchive => 'Ngừng hiển thị';

  @override
  String get modHide => 'Ẩn đánh giá';

  @override
  String get modNotVisible => 'Nội dung này không còn hiển thị với mọi người.';

  @override
  String get modPosition => 'Vị trí';

  @override
  String get modSimilar => 'Địa điểm tương tự ở gần';

  @override
  String modSubmittedBy(String name) {
    return 'Người gửi: $name';
  }

  @override
  String modReportedBy(String name) {
    return 'Người báo cáo: $name';
  }

  @override
  String modDuplicateReason(String reason) {
    return 'Người gửi giải thích: $reason';
  }

  @override
  String modNote(String note) {
    return 'Ghi chú: $note';
  }
}
