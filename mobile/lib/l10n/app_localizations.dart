import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show GlobalMaterialLocalizations;
import 'package:intl/intl.dart' as intl;

import 'app_localizations_vi.dart';

// ignore_for_file: type=lint

/// Callers can lookup localized strings with an instance of AppLocalizations
/// returned by `AppLocalizations.of(context)`.
///
/// Applications need to include `AppLocalizations.delegate()` in their app's
/// `localizationDelegates` list, and the locales they support in the app's
/// `supportedLocales` list. For example:
///
/// ```dart
/// import 'l10n/app_localizations.dart';
///
/// return MaterialApp(
///   localizationsDelegates: AppLocalizations.localizationsDelegates,
///   supportedLocales: AppLocalizations.supportedLocales,
///   home: MyApplicationHome(),
/// );
/// ```
///
/// ## Update pubspec.yaml
///
/// Please make sure to update your pubspec.yaml to include the following
/// packages:
///
/// ```yaml
/// dependencies:
///   # Internationalization support.
///   flutter_localizations:
///     sdk: flutter
///   intl: any # Use the pinned version from flutter_localizations
///
///   # Rest of dependencies
/// ```
///
/// ## iOS Applications
///
/// iOS applications define key application metadata, including supported
/// locales, in an Info.plist file that is built into the application bundle.
/// To configure the locales supported by your app, you’ll need to edit this
/// file.
///
/// First, open your project’s ios/Runner.xcworkspace Xcode workspace file.
/// Then, in the Project Navigator, open the Info.plist file under the Runner
/// project’s Runner folder.
///
/// Next, select the Information Property List item, select Add Item from the
/// Editor menu, then select Localizations from the pop-up menu.
///
/// Select and expand the newly-created Localizations item then, for each
/// locale your application supports, add a new item and select the locale
/// you wish to add from the pop-up menu in the Value field. This list should
/// be consistent with the languages listed in the AppLocalizations.supportedLocales
/// property.
abstract class AppLocalizations {
  AppLocalizations(String locale)
    : localeName = intl.Intl.canonicalizedLocale(locale.toString());

  final String localeName;

  static AppLocalizations of(BuildContext context) {
    return Localizations.of<AppLocalizations>(context, AppLocalizations)!;
  }

  static const LocalizationsDelegate<AppLocalizations> delegate =
      _AppLocalizationsDelegate();

  /// A list of this localizations delegate along with the default localizations
  /// delegates.
  ///
  /// Returns a list of localizations delegates containing this delegate along with
  /// GlobalMaterialLocalizations.delegates.
  ///
  /// Additional delegates can be added by appending to this list in
  /// MaterialApp. This list does not have to be used at all if a custom list
  /// of delegates is preferred or required.
  static const List<LocalizationsDelegate<dynamic>> localizationsDelegates =
      <LocalizationsDelegate<dynamic>>[
        delegate,
        ...GlobalMaterialLocalizations.delegates,
      ];

  /// A list of this localizations delegate's supported locales.
  static const List<Locale> supportedLocales = <Locale>[Locale('vi')];

  /// No description provided for @appTitle.
  ///
  /// In vi, this message translates to:
  /// **'Local Review Map'**
  String get appTitle;

  /// No description provided for @navExplore.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá'**
  String get navExplore;

  /// No description provided for @navSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu'**
  String get navSaved;

  /// No description provided for @navContribute.
  ///
  /// In vi, this message translates to:
  /// **'Đóng góp'**
  String get navContribute;

  /// No description provided for @navProfile.
  ///
  /// In vi, this message translates to:
  /// **'Cá nhân'**
  String get navProfile;

  /// No description provided for @search.
  ///
  /// In vi, this message translates to:
  /// **'Tìm địa điểm'**
  String get search;

  /// No description provided for @clearSearch.
  ///
  /// In vi, this message translates to:
  /// **'Xóa nội dung tìm'**
  String get clearSearch;

  /// No description provided for @showList.
  ///
  /// In vi, this message translates to:
  /// **'Xem danh sách'**
  String get showList;

  /// No description provided for @showMap.
  ///
  /// In vi, this message translates to:
  /// **'Xem bản đồ'**
  String get showMap;

  /// No description provided for @allCategories.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get allCategories;

  /// No description provided for @filters.
  ///
  /// In vi, this message translates to:
  /// **'Bộ lọc'**
  String get filters;

  /// No description provided for @filtersActive.
  ///
  /// In vi, this message translates to:
  /// **'Bộ lọc, đang dùng {count}'**
  String filtersActive(int count);

  /// No description provided for @sortBy.
  ///
  /// In vi, this message translates to:
  /// **'Sắp xếp danh sách'**
  String get sortBy;

  /// No description provided for @sortNearest.
  ///
  /// In vi, this message translates to:
  /// **'Gần nhất'**
  String get sortNearest;

  /// No description provided for @sortNewest.
  ///
  /// In vi, this message translates to:
  /// **'Mới nhất'**
  String get sortNewest;

  /// No description provided for @distance.
  ///
  /// In vi, this message translates to:
  /// **'Khoảng cách trong danh sách'**
  String get distance;

  /// No description provided for @anyDistance.
  ///
  /// In vi, this message translates to:
  /// **'Mọi nơi'**
  String get anyDistance;

  /// No description provided for @withinKm.
  ///
  /// In vi, this message translates to:
  /// **'{km} km'**
  String withinKm(int km);

  /// No description provided for @minRating.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get minRating;

  /// No description provided for @anyRating.
  ///
  /// In vi, this message translates to:
  /// **'Tất cả'**
  String get anyRating;

  /// No description provided for @ratingFrom.
  ///
  /// In vi, this message translates to:
  /// **'Từ {stars} ★'**
  String ratingFrom(int stars);

  /// No description provided for @clearFilters.
  ///
  /// In vi, this message translates to:
  /// **'Xóa bộ lọc'**
  String get clearFilters;

  /// No description provided for @applyFilters.
  ///
  /// In vi, this message translates to:
  /// **'Áp dụng'**
  String get applyFilters;

  /// No description provided for @distanceFromMap.
  ///
  /// In vi, this message translates to:
  /// **'Khoảng cách tính từ giữa bản đồ.'**
  String get distanceFromMap;

  /// No description provided for @distanceKm.
  ///
  /// In vi, this message translates to:
  /// **'{km} km'**
  String distanceKm(double km);

  /// No description provided for @distanceM.
  ///
  /// In vi, this message translates to:
  /// **'{meters} m'**
  String distanceM(int meters);

  /// No description provided for @listEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không tìm thấy địa điểm nào. Hãy thử từ khác, bớt bộ lọc hoặc thêm địa điểm còn thiếu.'**
  String get listEmpty;

  /// No description provided for @mapNoMatch.
  ///
  /// In vi, this message translates to:
  /// **'Không có địa điểm phù hợp ở khu vực này.'**
  String get mapNoMatch;

  /// No description provided for @placeDetails.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết'**
  String get placeDetails;

  /// No description provided for @viewDetails.
  ///
  /// In vi, this message translates to:
  /// **'Xem chi tiết'**
  String get viewDetails;

  /// No description provided for @viewOnMap.
  ///
  /// In vi, this message translates to:
  /// **'Xem trên bản đồ'**
  String get viewOnMap;

  /// No description provided for @openMapApp.
  ///
  /// In vi, this message translates to:
  /// **'Mở bằng ứng dụng bản đồ'**
  String get openMapApp;

  /// No description provided for @noMapApp.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được ứng dụng bản đồ nào.'**
  String get noMapApp;

  /// No description provided for @sharePlace.
  ///
  /// In vi, this message translates to:
  /// **'Chia sẻ địa điểm'**
  String get sharePlace;

  /// No description provided for @introSkip.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua'**
  String get introSkip;

  /// No description provided for @introNext.
  ///
  /// In vi, this message translates to:
  /// **'Tiếp'**
  String get introNext;

  /// No description provided for @introStart.
  ///
  /// In vi, this message translates to:
  /// **'Bắt đầu'**
  String get introStart;

  /// No description provided for @introPage.
  ///
  /// In vi, this message translates to:
  /// **'Trang {page} trên {total}'**
  String introPage(int page, int total);

  /// No description provided for @introExploreTitle.
  ///
  /// In vi, this message translates to:
  /// **'Khám phá quanh bạn'**
  String get introExploreTitle;

  /// No description provided for @introExplore.
  ///
  /// In vi, this message translates to:
  /// **'Tìm quán ăn, quán cà phê và địa điểm công cộng trên bản đồ, không cần tài khoản. Ứng dụng chỉ hỏi vị trí khi bạn bấm nút định vị trên bản đồ.'**
  String get introExplore;

  /// No description provided for @introReviewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá từ cộng đồng'**
  String get introReviewTitle;

  /// No description provided for @introReview.
  ///
  /// In vi, this message translates to:
  /// **'Xem mọi người nhận xét gì, lưu nơi bạn thích và chia sẻ trải nghiệm của mình.'**
  String get introReview;

  /// No description provided for @introContributeTitle.
  ///
  /// In vi, this message translates to:
  /// **'Thêm nơi còn thiếu'**
  String get introContributeTitle;

  /// No description provided for @introContribute.
  ///
  /// In vi, this message translates to:
  /// **'Biết một nơi hay mà bản đồ chưa có? Hãy thêm vào. Địa điểm mới được kiểm duyệt trước khi mọi người nhìn thấy.'**
  String get introContribute;

  /// No description provided for @errorNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung này không còn nữa.'**
  String get errorNotFound;

  /// No description provided for @photoOf.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh {number} trên {total}'**
  String photoOf(int number, int total);

  /// No description provided for @mapZoomIn.
  ///
  /// In vi, this message translates to:
  /// **'Phóng to bản đồ để xem địa điểm.'**
  String get mapZoomIn;

  /// No description provided for @mapTruncated.
  ///
  /// In vi, this message translates to:
  /// **'Khu vực này có nhiều địa điểm. Phóng to để xem thêm.'**
  String get mapTruncated;

  /// No description provided for @mapEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có địa điểm nào ở khu vực này.'**
  String get mapEmpty;

  /// No description provided for @myLocation.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí của tôi'**
  String get myLocation;

  /// No description provided for @locationDenied.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa cho phép dùng vị trí. Bạn vẫn có thể tự di chuyển bản đồ.'**
  String get locationDenied;

  /// No description provided for @locationDeniedForever.
  ///
  /// In vi, this message translates to:
  /// **'Hãy cho phép dùng vị trí trong phần cài đặt.'**
  String get locationDeniedForever;

  /// No description provided for @locationTurnedOff.
  ///
  /// In vi, this message translates to:
  /// **'Thiết bị đang tắt định vị.'**
  String get locationTurnedOff;

  /// No description provided for @locationNotFound.
  ///
  /// In vi, this message translates to:
  /// **'Chưa xác định được vị trí. Hãy thử lại.'**
  String get locationNotFound;

  /// No description provided for @openSettings.
  ///
  /// In vi, this message translates to:
  /// **'Mở cài đặt'**
  String get openSettings;

  /// No description provided for @close.
  ///
  /// In vi, this message translates to:
  /// **'Đóng'**
  String get close;

  /// No description provided for @noReviews.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có đánh giá'**
  String get noReviews;

  /// No description provided for @rating.
  ///
  /// In vi, this message translates to:
  /// **'★ {average} ({count} đánh giá)'**
  String rating(double average, int count);

  /// No description provided for @reviews.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get reviews;

  /// No description provided for @reviewsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Chưa có đánh giá nào.'**
  String get reviewsEmpty;

  /// No description provided for @sortHighest.
  ///
  /// In vi, this message translates to:
  /// **'Điểm cao'**
  String get sortHighest;

  /// No description provided for @sortLowest.
  ///
  /// In vi, this message translates to:
  /// **'Điểm thấp'**
  String get sortLowest;

  /// No description provided for @stars.
  ///
  /// In vi, this message translates to:
  /// **'{count} sao'**
  String stars(int count);

  /// No description provided for @reviewDate.
  ///
  /// In vi, this message translates to:
  /// **'{date}'**
  String reviewDate(DateTime date);

  /// No description provided for @writeReview.
  ///
  /// In vi, this message translates to:
  /// **'Viết đánh giá'**
  String get writeReview;

  /// No description provided for @editReview.
  ///
  /// In vi, this message translates to:
  /// **'Sửa đánh giá'**
  String get editReview;

  /// No description provided for @submitReview.
  ///
  /// In vi, this message translates to:
  /// **'Gửi đánh giá'**
  String get submitReview;

  /// No description provided for @reviewContent.
  ///
  /// In vi, this message translates to:
  /// **'Nhận xét (không bắt buộc)'**
  String get reviewContent;

  /// No description provided for @ratingRequired.
  ///
  /// In vi, this message translates to:
  /// **'Hãy chọn số sao'**
  String get ratingRequired;

  /// No description provided for @reviewSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu đánh giá.'**
  String get reviewSaved;

  /// No description provided for @myReview.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá của bạn'**
  String get myReview;

  /// No description provided for @reviewHidden.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá này không còn hiển thị, chỉ bạn nhìn thấy.'**
  String get reviewHidden;

  /// No description provided for @reviewOwnPlace.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không thể đánh giá địa điểm do mình thêm.'**
  String get reviewOwnPlace;

  /// No description provided for @reviewBlocked.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không thể viết đánh giá mới cho địa điểm này.'**
  String get reviewBlocked;

  /// No description provided for @deleteReview.
  ///
  /// In vi, this message translates to:
  /// **'Xóa đánh giá'**
  String get deleteReview;

  /// No description provided for @deleteReviewTitle.
  ///
  /// In vi, this message translates to:
  /// **'Xóa đánh giá này?'**
  String get deleteReviewTitle;

  /// No description provided for @deleteReviewMessage.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá và ảnh đính kèm sẽ bị xóa. Bạn không thể hoàn tác.'**
  String get deleteReviewMessage;

  /// No description provided for @keepReview.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get keepReview;

  /// No description provided for @reviewDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa đánh giá.'**
  String get reviewDeleted;

  /// No description provided for @errorReviewExists.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã đánh giá địa điểm này rồi. Gửi lại để thay nội dung cũ.'**
  String get errorReviewExists;

  /// No description provided for @pickLocation.
  ///
  /// In vi, this message translates to:
  /// **'Chọn vị trí'**
  String get pickLocation;

  /// No description provided for @pickLocationHelp.
  ///
  /// In vi, this message translates to:
  /// **'Di chuyển bản đồ để ghim nằm đúng lối vào địa điểm.'**
  String get pickLocationHelp;

  /// No description provided for @usePosition.
  ///
  /// In vi, this message translates to:
  /// **'Dùng vị trí này'**
  String get usePosition;

  /// No description provided for @pinTooFar.
  ///
  /// In vi, this message translates to:
  /// **'Hãy đặt ghim chính xác hơn rồi chọn lại.'**
  String get pinTooFar;

  /// No description provided for @pickOnMap.
  ///
  /// In vi, this message translates to:
  /// **'Chọn vị trí trên bản đồ'**
  String get pickOnMap;

  /// No description provided for @changePosition.
  ///
  /// In vi, this message translates to:
  /// **'Đổi vị trí'**
  String get changePosition;

  /// No description provided for @positionChosen.
  ///
  /// In vi, this message translates to:
  /// **'Đã chọn: {latitude}, {longitude}'**
  String positionChosen(String latitude, String longitude);

  /// No description provided for @positionRequired.
  ///
  /// In vi, this message translates to:
  /// **'Hãy chọn vị trí trên bản đồ'**
  String get positionRequired;

  /// No description provided for @savedPlaceholder.
  ///
  /// In vi, this message translates to:
  /// **'Các địa điểm bạn lưu sẽ xuất hiện ở đây.'**
  String get savedPlaceholder;

  /// No description provided for @explorePlaces.
  ///
  /// In vi, this message translates to:
  /// **'Tìm địa điểm để lưu'**
  String get explorePlaces;

  /// No description provided for @savePlace.
  ///
  /// In vi, this message translates to:
  /// **'Lưu địa điểm'**
  String get savePlace;

  /// No description provided for @unsavePlace.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ lưu'**
  String get unsavePlace;

  /// No description provided for @myPlaces.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm'**
  String get myPlaces;

  /// No description provided for @myReviewsEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa viết đánh giá nào.'**
  String get myReviewsEmpty;

  /// No description provided for @statusPending.
  ///
  /// In vi, this message translates to:
  /// **'Đang chờ duyệt'**
  String get statusPending;

  /// No description provided for @statusPublished.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng'**
  String get statusPublished;

  /// No description provided for @statusRejected.
  ///
  /// In vi, this message translates to:
  /// **'Không được duyệt'**
  String get statusRejected;

  /// No description provided for @statusArchived.
  ///
  /// In vi, this message translates to:
  /// **'Đã ngừng hiển thị'**
  String get statusArchived;

  /// No description provided for @placePending.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm này đang chờ duyệt, chỉ bạn nhìn thấy.'**
  String get placePending;

  /// No description provided for @placeRejected.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm này không được duyệt, chỉ bạn nhìn thấy.'**
  String get placeRejected;

  /// No description provided for @placeArchived.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm này đã ngừng hiển thị với mọi người.'**
  String get placeArchived;

  /// No description provided for @reportPlace.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo địa điểm'**
  String get reportPlace;

  /// No description provided for @reportReview.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo đánh giá'**
  String get reportReview;

  /// No description provided for @reportIntro.
  ///
  /// In vi, this message translates to:
  /// **'Người kiểm duyệt sẽ xem báo cáo của bạn. Người đăng không biết ai đã báo cáo.'**
  String get reportIntro;

  /// No description provided for @reportReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do'**
  String get reportReason;

  /// No description provided for @reasonIncorrect.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin sai'**
  String get reasonIncorrect;

  /// No description provided for @reasonDuplicate.
  ///
  /// In vi, this message translates to:
  /// **'Trùng địa điểm khác'**
  String get reasonDuplicate;

  /// No description provided for @reasonClosed.
  ///
  /// In vi, this message translates to:
  /// **'Đã đóng cửa hoặc không còn'**
  String get reasonClosed;

  /// No description provided for @reasonInappropriate.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung không phù hợp'**
  String get reasonInappropriate;

  /// No description provided for @reasonSpam.
  ///
  /// In vi, this message translates to:
  /// **'Quảng cáo, spam'**
  String get reasonSpam;

  /// No description provided for @reasonOther.
  ///
  /// In vi, this message translates to:
  /// **'Lý do khác'**
  String get reasonOther;

  /// No description provided for @reportDescription.
  ///
  /// In vi, this message translates to:
  /// **'Nói rõ hơn'**
  String get reportDescription;

  /// No description provided for @sendReport.
  ///
  /// In vi, this message translates to:
  /// **'Gửi báo cáo'**
  String get sendReport;

  /// No description provided for @reportSent.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi báo cáo. Cảm ơn bạn.'**
  String get reportSent;

  /// No description provided for @errorReportExists.
  ///
  /// In vi, this message translates to:
  /// **'Bạn đã báo cáo nội dung này. Báo cáo đang chờ xem xét.'**
  String get errorReportExists;

  /// No description provided for @suggestEdit.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất sửa'**
  String get suggestEdit;

  /// No description provided for @suggestIntro.
  ///
  /// In vi, this message translates to:
  /// **'Sửa những chỗ chưa đúng. Thay đổi chỉ hiện sau khi được duyệt.'**
  String get suggestIntro;

  /// No description provided for @currentValue.
  ///
  /// In vi, this message translates to:
  /// **'Hiện tại: {value}'**
  String currentValue(String value);

  /// No description provided for @suggestNote.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú cho người duyệt (không bắt buộc)'**
  String get suggestNote;

  /// No description provided for @sendSuggestion.
  ///
  /// In vi, this message translates to:
  /// **'Gửi đề xuất'**
  String get sendSuggestion;

  /// No description provided for @suggestionSent.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất của bạn đang chờ duyệt. Cảm ơn bạn đã giúp bản đồ chính xác hơn.'**
  String get suggestionSent;

  /// No description provided for @errorSuggestionPending.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất trước của bạn cho địa điểm này vẫn đang chờ duyệt.'**
  String get errorSuggestionPending;

  /// No description provided for @errorNoChanges.
  ///
  /// In vi, this message translates to:
  /// **'Bạn chưa thay đổi gì.'**
  String get errorNoChanges;

  /// No description provided for @contributeIntro.
  ///
  /// In vi, this message translates to:
  /// **'Biết một nơi hay mà bản đồ chưa có? Hãy thêm để mọi người cùng khám phá.'**
  String get contributeIntro;

  /// No description provided for @addPlace.
  ///
  /// In vi, this message translates to:
  /// **'Thêm địa điểm'**
  String get addPlace;

  /// No description provided for @placeName.
  ///
  /// In vi, this message translates to:
  /// **'Tên địa điểm'**
  String get placeName;

  /// No description provided for @category.
  ///
  /// In vi, this message translates to:
  /// **'Danh mục'**
  String get category;

  /// No description provided for @address.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ'**
  String get address;

  /// No description provided for @descriptionOptional.
  ///
  /// In vi, this message translates to:
  /// **'Mô tả (không bắt buộc)'**
  String get descriptionOptional;

  /// No description provided for @addPhotos.
  ///
  /// In vi, this message translates to:
  /// **'Thêm ảnh'**
  String get addPhotos;

  /// No description provided for @photosHelp.
  ///
  /// In vi, this message translates to:
  /// **'Tối đa {count} ảnh. Chỉ dùng ảnh bạn có quyền chia sẻ.'**
  String photosHelp(int count);

  /// No description provided for @photosUploading.
  ///
  /// In vi, this message translates to:
  /// **'Đang tải ảnh lên. Hãy đợi một chút.'**
  String get photosUploading;

  /// No description provided for @photosFailed.
  ///
  /// In vi, this message translates to:
  /// **'Có ảnh chưa tải lên được. Hãy thử lại hoặc bỏ ảnh đó.'**
  String get photosFailed;

  /// No description provided for @photoRetry.
  ///
  /// In vi, this message translates to:
  /// **'Tải lại ảnh'**
  String get photoRetry;

  /// No description provided for @photoRemove.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ ảnh'**
  String get photoRemove;

  /// No description provided for @chooseAvatar.
  ///
  /// In vi, this message translates to:
  /// **'Chọn ảnh đại diện mới'**
  String get chooseAvatar;

  /// No description provided for @removeAvatar.
  ///
  /// In vi, this message translates to:
  /// **'Xóa ảnh đại diện'**
  String get removeAvatar;

  /// No description provided for @submitPlace.
  ///
  /// In vi, this message translates to:
  /// **'Gửi địa điểm'**
  String get submitPlace;

  /// No description provided for @placeSubmittedTitle.
  ///
  /// In vi, this message translates to:
  /// **'Đã gửi'**
  String get placeSubmittedTitle;

  /// No description provided for @placeSubmittedEarlier.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm đã được gửi từ lần trước và đang chờ duyệt. Những thay đổi bạn làm sau lần gửi đó chưa được lưu.'**
  String get placeSubmittedEarlier;

  /// No description provided for @placeSubmitted.
  ///
  /// In vi, this message translates to:
  /// **'“{name}” đang chờ duyệt. Mọi người sẽ thấy địa điểm này sau khi được duyệt.'**
  String placeSubmitted(String name);

  /// No description provided for @done.
  ///
  /// In vi, this message translates to:
  /// **'Xong'**
  String get done;

  /// No description provided for @duplicateTitle.
  ///
  /// In vi, this message translates to:
  /// **'Có thể đã có địa điểm này'**
  String get duplicateTitle;

  /// No description provided for @duplicateIntro.
  ///
  /// In vi, this message translates to:
  /// **'Gần đó đã có địa điểm tương tự. Bấm để xem:'**
  String get duplicateIntro;

  /// No description provided for @distanceMeters.
  ///
  /// In vi, this message translates to:
  /// **'Cách {meters} m'**
  String distanceMeters(int meters);

  /// No description provided for @duplicateReason.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm của bạn khác thế nào?'**
  String get duplicateReason;

  /// No description provided for @duplicateCancel.
  ///
  /// In vi, this message translates to:
  /// **'Không gửi'**
  String get duplicateCancel;

  /// No description provided for @duplicateContinue.
  ///
  /// In vi, this message translates to:
  /// **'Vẫn gửi'**
  String get duplicateContinue;

  /// No description provided for @login.
  ///
  /// In vi, this message translates to:
  /// **'Đăng nhập'**
  String get login;

  /// No description provided for @logout.
  ///
  /// In vi, this message translates to:
  /// **'Đăng xuất'**
  String get logout;

  /// No description provided for @createAccount.
  ///
  /// In vi, this message translates to:
  /// **'Tạo tài khoản'**
  String get createAccount;

  /// No description provided for @forgotPassword.
  ///
  /// In vi, this message translates to:
  /// **'Quên mật khẩu?'**
  String get forgotPassword;

  /// No description provided for @backToExplore.
  ///
  /// In vi, this message translates to:
  /// **'Về trang khám phá'**
  String get backToExplore;

  /// No description provided for @email.
  ///
  /// In vi, this message translates to:
  /// **'Email'**
  String get email;

  /// No description provided for @password.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu'**
  String get password;

  /// No description provided for @newPassword.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu mới'**
  String get newPassword;

  /// No description provided for @showPassword.
  ///
  /// In vi, this message translates to:
  /// **'Hiện mật khẩu'**
  String get showPassword;

  /// No description provided for @hidePassword.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn mật khẩu'**
  String get hidePassword;

  /// No description provided for @displayName.
  ///
  /// In vi, this message translates to:
  /// **'Tên hiển thị'**
  String get displayName;

  /// No description provided for @username.
  ///
  /// In vi, this message translates to:
  /// **'Tên người dùng'**
  String get username;

  /// No description provided for @usernameHelp.
  ///
  /// In vi, this message translates to:
  /// **'3–30 ký tự: chữ không dấu, số hoặc dấu gạch dưới'**
  String get usernameHelp;

  /// No description provided for @bio.
  ///
  /// In vi, this message translates to:
  /// **'Giới thiệu'**
  String get bio;

  /// No description provided for @resetPassword.
  ///
  /// In vi, this message translates to:
  /// **'Đặt lại mật khẩu'**
  String get resetPassword;

  /// No description provided for @resetIntro.
  ///
  /// In vi, this message translates to:
  /// **'Nhập email của bạn để nhận mã đặt lại mật khẩu.'**
  String get resetIntro;

  /// No description provided for @sendCode.
  ///
  /// In vi, this message translates to:
  /// **'Gửi mã'**
  String get sendCode;

  /// No description provided for @resetCodeIntro.
  ///
  /// In vi, this message translates to:
  /// **'Nếu {email} có tài khoản, bạn sẽ nhận được mã trong vài phút. Hãy sao chép mã từ email vào đây.'**
  String resetCodeIntro(String email);

  /// No description provided for @resetCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã đặt lại'**
  String get resetCode;

  /// No description provided for @changePassword.
  ///
  /// In vi, this message translates to:
  /// **'Đổi mật khẩu'**
  String get changePassword;

  /// No description provided for @useAnotherEmail.
  ///
  /// In vi, this message translates to:
  /// **'Gửi lại hoặc dùng email khác'**
  String get useAnotherEmail;

  /// No description provided for @passwordChanged.
  ///
  /// In vi, this message translates to:
  /// **'Đã đổi mật khẩu. Hãy đăng nhập lại.'**
  String get passwordChanged;

  /// No description provided for @editProfile.
  ///
  /// In vi, this message translates to:
  /// **'Sửa hồ sơ'**
  String get editProfile;

  /// No description provided for @profileSaved.
  ///
  /// In vi, this message translates to:
  /// **'Đã lưu hồ sơ.'**
  String get profileSaved;

  /// No description provided for @save.
  ///
  /// In vi, this message translates to:
  /// **'Lưu'**
  String get save;

  /// No description provided for @retry.
  ///
  /// In vi, this message translates to:
  /// **'Thử lại'**
  String get retry;

  /// No description provided for @fieldRequired.
  ///
  /// In vi, this message translates to:
  /// **'Không được để trống'**
  String get fieldRequired;

  /// No description provided for @fieldEmailInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Email không hợp lệ'**
  String get fieldEmailInvalid;

  /// No description provided for @fieldPasswordShort.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu cần ít nhất 8 ký tự'**
  String get fieldPasswordShort;

  /// No description provided for @fieldUsernameInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Dùng 3–30 ký tự: chữ không dấu, số hoặc dấu gạch dưới'**
  String get fieldUsernameInvalid;

  /// No description provided for @fieldPlaceNameShort.
  ///
  /// In vi, this message translates to:
  /// **'Tên cần ít nhất 2 ký tự'**
  String get fieldPlaceNameShort;

  /// No description provided for @fieldAddressShort.
  ///
  /// In vi, this message translates to:
  /// **'Địa chỉ cần ít nhất 5 ký tự'**
  String get fieldAddressShort;

  /// No description provided for @fieldReasonShort.
  ///
  /// In vi, this message translates to:
  /// **'Hãy viết ít nhất 5 ký tự'**
  String get fieldReasonShort;

  /// No description provided for @errorCategory.
  ///
  /// In vi, this message translates to:
  /// **'Danh mục này không còn dùng được. Hãy chọn danh mục khác.'**
  String get errorCategory;

  /// No description provided for @errorPhotoInvalid.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh phải là JPEG, PNG hoặc WebP và không quá 5 MB.'**
  String get errorPhotoInvalid;

  /// No description provided for @errorPhotoExpired.
  ///
  /// In vi, this message translates to:
  /// **'Ảnh không còn dùng được. Hãy bỏ ảnh và chọn lại.'**
  String get errorPhotoExpired;

  /// No description provided for @errorNetwork.
  ///
  /// In vi, this message translates to:
  /// **'Không kết nối được máy chủ. Kiểm tra mạng rồi thử lại.'**
  String get errorNetwork;

  /// No description provided for @errorInvalidCredentials.
  ///
  /// In vi, this message translates to:
  /// **'Email hoặc mật khẩu không đúng.'**
  String get errorInvalidCredentials;

  /// No description provided for @errorEmailUsed.
  ///
  /// In vi, this message translates to:
  /// **'Email này đã có tài khoản.'**
  String get errorEmailUsed;

  /// No description provided for @errorUsernameUsed.
  ///
  /// In vi, this message translates to:
  /// **'Tên người dùng này đã có người dùng.'**
  String get errorUsernameUsed;

  /// No description provided for @errorResetCode.
  ///
  /// In vi, this message translates to:
  /// **'Mã không đúng hoặc đã hết hạn.'**
  String get errorResetCode;

  /// No description provided for @errorRateLimited.
  ///
  /// In vi, this message translates to:
  /// **'Bạn thử quá nhiều lần. Hãy đợi một phút.'**
  String get errorRateLimited;

  /// No description provided for @errorValidation.
  ///
  /// In vi, this message translates to:
  /// **'Thông tin chưa hợp lệ. Hãy kiểm tra lại.'**
  String get errorValidation;

  /// No description provided for @errorSessionEnded.
  ///
  /// In vi, this message translates to:
  /// **'Phiên đăng nhập đã kết thúc. Hãy đăng nhập lại.'**
  String get errorSessionEnded;

  /// No description provided for @errorUnexpected.
  ///
  /// In vi, this message translates to:
  /// **'Đã có lỗi xảy ra. Hãy thử lại sau.'**
  String get errorUnexpected;

  /// No description provided for @telemetryQuestion.
  ///
  /// In vi, this message translates to:
  /// **'Cho phép ứng dụng gửi thống kê sử dụng và báo lỗi ẩn danh để cải thiện chất lượng?'**
  String get telemetryQuestion;

  /// No description provided for @telemetryDetails.
  ///
  /// In vi, this message translates to:
  /// **'Chi tiết'**
  String get telemetryDetails;

  /// No description provided for @telemetryRefuse.
  ///
  /// In vi, this message translates to:
  /// **'Không'**
  String get telemetryRefuse;

  /// No description provided for @telemetryAllow.
  ///
  /// In vi, this message translates to:
  /// **'Đồng ý'**
  String get telemetryAllow;

  /// No description provided for @privacy.
  ///
  /// In vi, this message translates to:
  /// **'Quyền riêng tư'**
  String get privacy;

  /// No description provided for @contactSupport.
  ///
  /// In vi, this message translates to:
  /// **'Liên hệ hỗ trợ'**
  String get contactSupport;

  /// No description provided for @noMailApp.
  ///
  /// In vi, this message translates to:
  /// **'Không mở được ứng dụng email. Hãy viết tới {address}.'**
  String noMailApp(String address);

  /// No description provided for @telemetryShare.
  ///
  /// In vi, this message translates to:
  /// **'Gửi thống kê sử dụng và báo lỗi'**
  String get telemetryShare;

  /// No description provided for @telemetryExplanation.
  ///
  /// In vi, this message translates to:
  /// **'Khi bật, ứng dụng gửi về máy chủ của Local Review Map: thao tác bạn đã làm (ví dụ mở ứng dụng, xem một địa điểm), số kết quả tìm kiếm, loại lỗi và vị trí lỗi trong mã nguồn, phiên bản ứng dụng và hệ điều hành.\n\nDữ liệu gắn với một mã ngẫu nhiên, không gắn với tài khoản của bạn. Ứng dụng không gửi email, nội dung bạn viết, từ khóa tìm kiếm hay vị trí của bạn. Dữ liệu bị xóa sau 180 ngày.\n\nTắt mục này thì ứng dụng ngừng gửi ngay.'**
  String get telemetryExplanation;

  /// No description provided for @activity.
  ///
  /// In vi, this message translates to:
  /// **'Hoạt động'**
  String get activity;

  /// No description provided for @activityEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Khi địa điểm được duyệt hoặc có đánh giá mới, bạn sẽ thấy ở đây.'**
  String get activityEmpty;

  /// No description provided for @actPlaceApproved.
  ///
  /// In vi, this message translates to:
  /// **'“{name}” đã được duyệt.'**
  String actPlaceApproved(String name);

  /// No description provided for @actPlaceRejected.
  ///
  /// In vi, this message translates to:
  /// **'“{name}” không được duyệt.'**
  String actPlaceRejected(String name);

  /// No description provided for @actPlaceArchived.
  ///
  /// In vi, this message translates to:
  /// **'“{name}” đã ngừng hiển thị.'**
  String actPlaceArchived(String name);

  /// No description provided for @actPlaceRestored.
  ///
  /// In vi, this message translates to:
  /// **'“{name}” đã hiển thị trở lại.'**
  String actPlaceRestored(String name);

  /// No description provided for @actPlaceEdited.
  ///
  /// In vi, this message translates to:
  /// **'Người kiểm duyệt đã sửa “{name}”.'**
  String actPlaceEdited(String name);

  /// No description provided for @actReviewHidden.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá của bạn về “{name}” đã bị ẩn.'**
  String actReviewHidden(String name);

  /// No description provided for @actReviewRemoved.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá của bạn về “{name}” đã bị gỡ.'**
  String actReviewRemoved(String name);

  /// No description provided for @actReviewRestored.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá của bạn về “{name}” đã hiển thị trở lại.'**
  String actReviewRestored(String name);

  /// No description provided for @actSuggestionApproved.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất sửa “{name}” đã được áp dụng.'**
  String actSuggestionApproved(String name);

  /// No description provided for @actSuggestionRejected.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất sửa “{name}” không được duyệt.'**
  String actSuggestionRejected(String name);

  /// No description provided for @actReportHandled.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo của bạn về “{name}” đã được xem xét.'**
  String actReportHandled(String name);

  /// No description provided for @actReviewReceived.
  ///
  /// In vi, this message translates to:
  /// **'“{name}” có đánh giá mới: {rating} sao.'**
  String actReviewReceived(String name, int rating);

  /// No description provided for @statsSubmitted.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm đã gửi'**
  String get statsSubmitted;

  /// No description provided for @statsPublished.
  ///
  /// In vi, this message translates to:
  /// **'Đã đăng'**
  String get statsPublished;

  /// No description provided for @statsRejected.
  ///
  /// In vi, this message translates to:
  /// **'Không được duyệt'**
  String get statsRejected;

  /// No description provided for @statsReviews.
  ///
  /// In vi, this message translates to:
  /// **'Đánh giá'**
  String get statsReviews;

  /// No description provided for @deleteAccount.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tài khoản'**
  String get deleteAccount;

  /// No description provided for @deleteAccountIntro.
  ///
  /// In vi, this message translates to:
  /// **'Sẽ bị xóa: email, mật khẩu, tên, ảnh đại diện, phần giới thiệu và các địa điểm đã lưu.\n\nSẽ được giữ lại: địa điểm, đánh giá và ảnh bạn đã đăng, hiển thị là của “Người dùng đã xóa”. Nếu muốn, hãy xóa đánh giá trước.\n\nNhập mật khẩu để tiếp tục.'**
  String get deleteAccountIntro;

  /// No description provided for @deleteAccountConfirm.
  ///
  /// In vi, this message translates to:
  /// **'Xóa tài khoản này?'**
  String get deleteAccountConfirm;

  /// No description provided for @deleteAccountFinal.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không thể hoàn tác.'**
  String get deleteAccountFinal;

  /// No description provided for @keep.
  ///
  /// In vi, this message translates to:
  /// **'Giữ lại'**
  String get keep;

  /// No description provided for @accountDeleted.
  ///
  /// In vi, this message translates to:
  /// **'Đã xóa tài khoản.'**
  String get accountDeleted;

  /// No description provided for @errorPasswordIncorrect.
  ///
  /// In vi, this message translates to:
  /// **'Mật khẩu không đúng.'**
  String get errorPasswordIncorrect;

  /// No description provided for @errorPlaceChanged.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm đã thay đổi từ lúc bạn mở. Hãy xem lại.'**
  String get errorPlaceChanged;

  /// No description provided for @errorAlreadyDecided.
  ///
  /// In vi, this message translates to:
  /// **'Mục này đã được xử lý.'**
  String get errorAlreadyDecided;

  /// No description provided for @errorForbidden.
  ///
  /// In vi, this message translates to:
  /// **'Bạn không có quyền làm việc này.'**
  String get errorForbidden;

  /// No description provided for @moderation.
  ///
  /// In vi, this message translates to:
  /// **'Kiểm duyệt'**
  String get moderation;

  /// No description provided for @modReports.
  ///
  /// In vi, this message translates to:
  /// **'Báo cáo'**
  String get modReports;

  /// No description provided for @modSuggestions.
  ///
  /// In vi, this message translates to:
  /// **'Đề xuất'**
  String get modSuggestions;

  /// No description provided for @modEmpty.
  ///
  /// In vi, this message translates to:
  /// **'Không còn mục nào đang chờ.'**
  String get modEmpty;

  /// No description provided for @modReason.
  ///
  /// In vi, this message translates to:
  /// **'Lý do'**
  String get modReason;

  /// No description provided for @modReasonHelp.
  ///
  /// In vi, this message translates to:
  /// **'Chỉ người kiểm duyệt nhìn thấy.'**
  String get modReasonHelp;

  /// No description provided for @cancel.
  ///
  /// In vi, this message translates to:
  /// **'Hủy'**
  String get cancel;

  /// No description provided for @confirm.
  ///
  /// In vi, this message translates to:
  /// **'Xác nhận'**
  String get confirm;

  /// No description provided for @modDone.
  ///
  /// In vi, this message translates to:
  /// **'Đã xử lý.'**
  String get modDone;

  /// No description provided for @modApprove.
  ///
  /// In vi, this message translates to:
  /// **'Duyệt'**
  String get modApprove;

  /// No description provided for @modReject.
  ///
  /// In vi, this message translates to:
  /// **'Từ chối'**
  String get modReject;

  /// No description provided for @modDismiss.
  ///
  /// In vi, this message translates to:
  /// **'Bỏ qua'**
  String get modDismiss;

  /// No description provided for @modResolve.
  ///
  /// In vi, this message translates to:
  /// **'Đã giải quyết'**
  String get modResolve;

  /// No description provided for @modArchive.
  ///
  /// In vi, this message translates to:
  /// **'Ngừng hiển thị'**
  String get modArchive;

  /// No description provided for @modHide.
  ///
  /// In vi, this message translates to:
  /// **'Ẩn đánh giá'**
  String get modHide;

  /// No description provided for @modNotVisible.
  ///
  /// In vi, this message translates to:
  /// **'Nội dung này không còn hiển thị với mọi người.'**
  String get modNotVisible;

  /// No description provided for @modPosition.
  ///
  /// In vi, this message translates to:
  /// **'Vị trí'**
  String get modPosition;

  /// No description provided for @modSimilar.
  ///
  /// In vi, this message translates to:
  /// **'Địa điểm tương tự ở gần'**
  String get modSimilar;

  /// No description provided for @modSubmittedBy.
  ///
  /// In vi, this message translates to:
  /// **'Người gửi: {name}'**
  String modSubmittedBy(String name);

  /// No description provided for @modReportedBy.
  ///
  /// In vi, this message translates to:
  /// **'Người báo cáo: {name}'**
  String modReportedBy(String name);

  /// No description provided for @modDuplicateReason.
  ///
  /// In vi, this message translates to:
  /// **'Người gửi giải thích: {reason}'**
  String modDuplicateReason(String reason);

  /// No description provided for @modNote.
  ///
  /// In vi, this message translates to:
  /// **'Ghi chú: {note}'**
  String modNote(String note);
}

class _AppLocalizationsDelegate
    extends LocalizationsDelegate<AppLocalizations> {
  const _AppLocalizationsDelegate();

  @override
  Future<AppLocalizations> load(Locale locale) {
    return SynchronousFuture<AppLocalizations>(lookupAppLocalizations(locale));
  }

  @override
  bool isSupported(Locale locale) =>
      <String>['vi'].contains(locale.languageCode);

  @override
  bool shouldReload(_AppLocalizationsDelegate old) => false;
}

AppLocalizations lookupAppLocalizations(Locale locale) {
  // Lookup logic when only language code is specified.
  switch (locale.languageCode) {
    case 'vi':
      return AppLocalizationsVi();
  }

  throw FlutterError(
    'AppLocalizations.delegate failed to load unsupported locale "$locale". This is likely '
    'an issue with the localizations generation tool. Please file an issue '
    'on GitHub with a reproducible sample app and the gen-l10n configuration '
    'that was used.',
  );
}
