import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import '../core/app_config.dart';
import '../models/course_model.dart';
import '../models/category_model.dart';
import '../models/review_model.dart';
import '../models/app_feature_model.dart';
import '../models/diy_kit_video_model.dart';
import '../features/home/models/hero_banner_model.dart';
import '../screens/store/models/store_models.dart';
import 'auth_token_store.dart';

/// Exception thrown by [ApiService] with a clean, user-readable backend message.
class ApiException implements Exception {
  final String message;
  final int? statusCode;

  const ApiException(this.message, {this.statusCode});

  @override
  String toString() => message;
}

/// Central API service communicating with the Edukkit REST Backend (`urls.py`).
///
/// Automatically attaches `Authorization: Bearer <custom_jwt_or_firebase_id_token>`
/// to all authenticated endpoints.
class ApiService {
  static String get baseUrl =>
      AppConfig.apiBaseUrl.trim().replaceAll(RegExp(r'/+$'), '');

  /// Cache of presigned course thumbnails keyed by course ID so `/my-learning/`
  /// entries that return raw `s3://` URIs can still render their presigned image.
  static final Map<String, String> _presignedCourseThumbnails = {};

  final Dio _dio;

  static const Set<String> _publicAuthPaths = {
    '/auth/register',
    '/auth/custom-register',
    '/auth/custom-login',
  };

  ApiService()
      : _dio = Dio(
          BaseOptions(
            baseUrl: baseUrl,
            connectTimeout: const Duration(seconds: 30),
            receiveTimeout: const Duration(seconds: 30),
            headers: const {'Content-Type': 'application/json'},
          ),
        ) {
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          options.baseUrl = baseUrl;

          final isPublic = _publicAuthPaths.contains(options.path);
          if (!isPublic && options.headers['Authorization'] == null) {
            final token = await AuthTokenStore.getActiveBearerToken();
            if (token != null && token.isNotEmpty) {
              options.headers['Authorization'] = 'Bearer $token';
            }
          }
          return handler.next(options);
        },
        onError: (DioException e, handler) {
          if (e.response?.statusCode == 401) {
            debugPrint(
              '[ApiService] 401 Unauthorized on ${e.requestOptions.path}: ${e.response?.data}',
            );
          }
          return handler.next(e);
        },
      ),
    );
  }

  /// Extracts a clean human-readable error message from a backend DioException.
  static String extractErrorMessage(
    Object error, {
    String fallback = 'Something went wrong. Please try again.',
  }) {
    if (error is ApiException) return error.message;
    if (error is DioException) {
      final data = error.response?.data;
      if (data is Map) {
        for (final key in ['detail', 'error', 'message']) {
          final val = data[key];
          if (val is String && val.trim().isNotEmpty) return val.trim();
          if (val is List && val.isNotEmpty) return val.first.toString();
        }
        // DRF field validation errors: { "email": ["Already exists"] }
        for (final entry in data.entries) {
          final v = entry.value;
          if (v is List && v.isNotEmpty) {
            return '${entry.key}: ${v.first}';
          } else if (v is String && v.trim().isNotEmpty) {
            return v.trim();
          }
        }
      } else if (data is String && data.trim().isNotEmpty && data.length < 200) {
        return data.trim();
      }
      if (error.type == DioExceptionType.connectionTimeout ||
          error.type == DioExceptionType.receiveTimeout) {
        return 'Server is waking up or timed out. Please try again in a moment.';
      }
      if (error.type == DioExceptionType.connectionError) {
        return 'Cannot reach server. Please check your internet connection.';
      }
      final code = error.response?.statusCode;
      if (code != null) {
        return 'Request failed (HTTP $code).';
      }
    }
    return fallback;
  }

  // ─── 1. AUTHENTICATION (auth.py) ──────────────────────────────────────────

  /// `POST /api/auth/custom-register`
  /// Registers a student with email + password (no Firebase required) and saves the JWT `access_token`.
  Future<Map<String, dynamic>> customRegister({
    required String name,
    required String email,
    required String password,
    String? phone,
  }) async {
    try {
      final payload = <String, dynamic>{
        'name': name.trim(),
        'email': email.trim(),
        'password': password,
      };
      if (phone != null && phone.trim().isNotEmpty) {
        payload['phone'] = phone.trim();
      }

      final response = await _dio.post('/auth/custom-register', data: payload);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        final token = (data['access_token'] ?? data['id_token'] ?? '').toString();
        if (token.isNotEmpty) {
          await AuthTokenStore.saveCustomJwt(token);
        }
        return data;
      }
      throw const ApiException('Registration failed. Please try again.');
    } on DioException catch (e) {
      throw ApiException(
        extractErrorMessage(e, fallback: 'Sign-up failed. Please try again.'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// `POST /api/auth/custom-login`
  /// Authenticates with email + password and saves the returned JWT `access_token`.
  Future<Map<String, dynamic>> customLogin({
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/custom-login',
        data: {
          'email': email.trim(),
          'password': password,
        },
      );
      if (response.statusCode == 200 && response.data is Map) {
        final data = Map<String, dynamic>.from(response.data as Map);
        final token = (data['access_token'] ?? data['id_token'] ?? '').toString();
        if (token.isNotEmpty) {
          await AuthTokenStore.saveCustomJwt(token);
        }
        return data;
      }
      throw const ApiException('Invalid email or password.');
    } on DioException catch (e) {
      throw ApiException(
        extractErrorMessage(e, fallback: 'Login failed. Please check your credentials.'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// `POST /api/auth/register`
  /// Creates a student account in Firebase Authentication + Postgres backend.
  Future<Map<String, dynamic>> registerFirebaseAccount({
    required String name,
    required String email,
    required String password,
  }) async {
    try {
      final response = await _dio.post(
        '/auth/register',
        data: {
          'name': name.trim(),
          'email': email.trim(),
          'password': password,
        },
      );
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
      throw const ApiException('Account registration failed.');
    } on DioException catch (e) {
      throw ApiException(
        extractErrorMessage(e, fallback: 'Registration failed.'),
        statusCode: e.response?.statusCode,
      );
    }
  }

  /// `POST /api/auth/login`
  /// Verifies the Firebase ID token sent in `Authorization: Bearer ...`, updates `last_login`,
  /// and returns the user profile (`user_id`, `email`, `name`, `role`).
  Future<Map<String, dynamic>?> loginWithFirebaseToken(String firebaseIdToken) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        options: Options(
          headers: {'Authorization': 'Bearer $firebaseIdToken'},
        ),
      );
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e) {
      debugPrint('[ApiService] loginWithFirebaseToken error: $e');
    }
    return null;
  }

  /// `GET /api/auth/me`
  /// Returns the currently logged-in user's profile (works with either Firebase token or custom JWT).
  Future<Map<String, dynamic>?> getMe({String? overrideToken}) async {
    try {
      final response = await _dio.get(
        '/auth/me',
        options: overrideToken != null
            ? Options(headers: {'Authorization': 'Bearer $overrideToken'})
            : null,
      );
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } on DioException catch (e) {
      if (e.response?.statusCode == 401) {
        return null;
      }
      debugPrint('[ApiService] getMe error: ${e.message}');
    } catch (e) {
      debugPrint('[ApiService] getMe error: $e');
    }
    return null;
  }

  /// Backward-compatible wrapper to sync a Firebase user via `POST /api/auth/login`.
  Future<Map<String, dynamic>?> syncUser({
    required String firebaseUid,
    required String name,
    required String email,
    String? photoUrl,
  }) async {
    final token = await AuthTokenStore.getActiveBearerToken();
    if (token == null || token.isEmpty) return null;
    return loginWithFirebaseToken(token);
  }

  // ─── 2. HOME & STORE CATALOG ──────────────────────────────────────────────

  /// `GET /api/banners`
  /// Returns active app banners ordered by `order_index` (optional `?target_type=home|course|product|external`).
  Future<List<HeroBannerModel>> getBanners({String? targetType}) async {
    try {
      final params = <String, dynamic>{};
      if (targetType != null && targetType.trim().isNotEmpty) {
        params['target_type'] = targetType.trim();
      }
      final response = await _dio.get('/banners', queryParameters: params);
      if (response.statusCode == 200 && response.data is List) {
        final banners = (response.data as List)
            .whereType<Map>()
            .map((json) => HeroBannerModel.fromBackendJson(Map<String, dynamic>.from(json)))
            .where((b) => b.isActive)
            .toList()
          ..sort((a, b) => a.displayOrder.compareTo(b.displayOrder));
        return banners;
      }
    } catch (e) {
      debugPrint('[ApiService] getBanners error: $e');
    }
    return [];
  }

  /// `GET /api/categories`
  /// Returns all active course categories (`id`, `name`, `slug`, `description`).
  Future<List<CategoryModel>> getCategories() async {
    try {
      final response = await _dio.get('/categories');
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .whereType<Map>()
            .map((json) => CategoryModel.fromJson(Map<String, dynamic>.from(json)))
            .where((c) => c.isActive)
            .toList();
      }
    } catch (e) {
      debugPrint('[ApiService] getCategories error: $e');
    }
    return [];
  }

  /// `GET /api/courses`
  /// Returns all published courses (optional `?category=<name>`), with presigned thumbnail URLs.
  Future<List<CourseModel>> getCourses({String? category}) async {
    try {
      final params = <String, dynamic>{};
      if (category != null && category.trim().isNotEmpty && category != 'All') {
        params['category'] = category.trim();
      }

      final response = await _dio.get('/courses', queryParameters: params);
      if (response.statusCode == 200 && response.data is List) {
        final courses = (response.data as List)
            .whereType<Map>()
            .map((raw) => CourseModel.fromJson(Map<String, dynamic>.from(raw)))
            .toList();
        for (final c in courses) {
          if (c.thumbnailUrl.startsWith('http')) {
            _presignedCourseThumbnails[c.id] = c.thumbnailUrl;
          }
        }
        return courses;
      }
    } catch (e) {
      debugPrint('[ApiService] getCourses error: $e');
    }
    return [];
  }

  /// `GET /api/courses/<course_id>`
  /// Returns full course details plus its ordered lessons list (metadata + `notes_pdf` URLs).
  Future<CourseModel?> getCourseDetail(String courseId) async {
    try {
      final response = await _dio.get('/courses/$courseId');
      if (response.statusCode == 200 && response.data is Map) {
        final course = CourseModel.fromJson(Map<String, dynamic>.from(response.data as Map));
        if (course.thumbnailUrl.startsWith('http')) {
          _presignedCourseThumbnails[course.id] = course.thumbnailUrl;
        }
        return course;
      }
    } catch (e) {
      debugPrint('[ApiService] getCourseDetail error: $e');
    }
    return null;
  }

  /// `GET /api/products`
  /// Returns all active store products (optional `?product_type=diy_kit|electronics` or `?category=<name>`).
  Future<List<StoreProduct>> getProducts({
    String? productType,
    String? category,
  }) async {
    try {
      final params = <String, dynamic>{};
      if (productType != null && productType.trim().isNotEmpty) {
        params['product_type'] = productType.trim();
      }
      if (category != null && category.trim().isNotEmpty) {
        params['category'] = category.trim();
      }

      final response = await _dio.get('/products', queryParameters: params);
      if (response.statusCode == 200 && response.data is List) {
        return (response.data as List)
            .whereType<Map>()
            .map((json) => StoreProduct.fromBackendJson(Map<String, dynamic>.from(json)))
            .toList();
      }
    } catch (e) {
      debugPrint('[ApiService] getProducts error: $e');
    }
    return [];
  }

  /// `GET /api/products/<product_id>`
  /// Returns full details for a single product.
  Future<StoreProduct?> getProductDetail(String productId) async {
    try {
      final response = await _dio.get('/products/$productId');
      if (response.statusCode == 200 && response.data is Map) {
        return StoreProduct.fromBackendJson(Map<String, dynamic>.from(response.data as Map));
      }
    } catch (e) {
      debugPrint('[ApiService] getProductDetail error: $e');
    }
    return null;
  }

  /// Client-side search across live `/api/courses` and `/api/products`.
  Future<List<Map<String, dynamic>>> searchCatalog(String query) async {
    final trimmed = query.trim().toLowerCase();
    if (trimmed.isEmpty) return [];

    final results = <Map<String, dynamic>>[];
    try {
      final courses = await getCourses();
      for (final c in courses) {
        final haystack = '${c.title} ${c.description} ${c.category} ${c.instructor}'.toLowerCase();
        if (haystack.contains(trimmed)) {
          results.add({
            'id': c.id,
            'title': c.title,
            'description': c.description,
            'category': c.category,
            'price': c.price,
            'thumbnail': c.thumbnailUrl,
            'rating': c.rating,
            'type': 'course',
          });
        }
      }

      if (AppConfig.showStore) {
        final products = await getProducts();
        for (final p in products) {
          final haystack = '${p.name} ${p.description} ${p.categoryName}'.toLowerCase();
          if (haystack.contains(trimmed)) {
            results.add({
              'id': p.id,
              'title': p.name,
              'name': p.name,
              'description': p.description,
              'category': p.categoryName,
              'price': p.price,
              'thumbnail': p.images.isNotEmpty ? p.images.first : '',
              'rating': p.rating,
              'type': p.isDIYKit ? 'diy_kit' : 'product',
            });
          }
        }
      }
    } catch (e) {
      debugPrint('[ApiService] searchCatalog error: $e');
    }
    return results;
  }

  // ─── 3. MY LEARNING & COURSE ACCESS (learning.py) ─────────────────────────

  /// `GET /api/my-learning/`
  /// Returns all courses the logged-in user owns (`CourseEntitlement` with `status="ACTIVE"`).
  Future<List<Map<String, dynamic>>> getMyLearning() async {
    try {
      final response = await _dio.get('/my-learning/');
      if (response.statusCode == 200) {
        final List<dynamic> rawList;
        if (response.data is List) {
          rawList = response.data as List;
        } else if (response.data is Map) {
          rawList = [response.data];
        } else {
          return [];
        }

        // If any entry has a raw s3:// thumbnail and cache is empty, warm cache from /courses
        final needsThumbnails = rawList.any(
          (item) =>
              item is Map &&
              (item['thumbnail']?.toString().startsWith('s3://') ?? false) &&
              !_presignedCourseThumbnails.containsKey(item['id']?.toString()),
        );
        if (needsThumbnails) {
          await getCourses();
        }

        return rawList.whereType<Map>().map((raw) {
          final map = Map<String, dynamic>.from(raw);
          final idStr = map['id']?.toString() ?? '';
          final thumb = map['thumbnail']?.toString() ?? '';
          if (thumb.startsWith('s3://') && _presignedCourseThumbnails.containsKey(idStr)) {
            map['thumbnail'] = _presignedCourseThumbnails[idStr];
          }
          return map;
        }).toList();
      }
    } catch (e) {
      debugPrint('[ApiService] getMyLearning error: $e');
    }
    return [];
  }

  /// `GET /api/my-learning/check/<course_id>`
  /// Checks whether the logged-in user can access a specific course (`is_free`, `is_owned`, `entitlement_status`).
  Future<Map<String, dynamic>> getCourseAccess(String courseId) async {
    try {
      final response = await _dio.get('/my-learning/check/$courseId');
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e) {
      debugPrint('[ApiService] getCourseAccess error: $e');
    }
    return {
      'course_id': courseId,
      'is_free': AppConfig.freeOnlyMode,
      'is_owned': false,
      'entitlement_status': 'NOT_PURCHASED',
    };
  }

  /// Enrols the authenticated user in a FREE course via `POST /api/payments/cashfree/create`
  /// (backend grants `CourseEntitlement` immediately when `total_payable == 0`).
  Future<Map<String, dynamic>> enrolFreeCourse(
    int courseId, {
    String? customerName,
    String? customerEmail,
    String? customerPhone,
  }) async {
    final hasSession = await AuthTokenStore.hasActiveSession();
    if (!hasSession) {
      return {'error': 'Please sign in to enrol in a course.'};
    }

    final result = await createPaymentOrder(
      customerName: (customerName != null && customerName.trim().isNotEmpty)
          ? customerName.trim()
          : 'Edukkit Student',
      customerEmail: (customerEmail != null && customerEmail.trim().isNotEmpty)
          ? customerEmail.trim()
          : 'student@edukkit.com',
      customerPhone: (customerPhone != null && customerPhone.trim().isNotEmpty)
          ? customerPhone.trim()
          : '9999999999',
      items: [
        {
          'item_type': 'course',
          'item_id': courseId,
          'quantity': 1,
        },
      ],
    );

    if (result['success'] == true || result['is_free'] == true) {
      return {
        'success': true,
        'already_enrolled': false,
        'order_id': result['order_id'],
      };
    }

    return {'error': result['error'] ?? 'Could not enrol right now. Please try again.'};
  }

  // ─── 4. VIDEO PLAYBACK (video.py) ─────────────────────────────────────────

  /// `GET /api/video/authorize/<lesson_id>`
  /// Checks `CourseEntitlement` (or `is_free_preview`) and returns a time-limited Bunny Stream `signed_url`.
  Future<Map<String, dynamic>> getVideoToken(int lessonId) async {
    try {
      final response = await _dio.get('/video/authorize/$lessonId');
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final detail = extractErrorMessage(e, fallback: 'Could not load video.');
      if (status == 403) {
        return {
          'error': detail,
          'status_code': 403,
          'requires_purchase': true,
        };
      }
      if (status == 404) {
        return {
          'error': detail,
          'status_code': 404,
          'not_uploaded': true,
        };
      }
      debugPrint('[ApiService] getVideoToken error ($status): $detail');
      return {'error': detail, 'status_code': status};
    } catch (e) {
      debugPrint('[ApiService] getVideoToken error: $e');
    }
    return {'error': 'Could not load video.'};
  }

  /// `GET /api/video/preview/<lesson_id>`
  /// Returns a Bunny Stream `signed_url` for lessons marked `is_free_preview=True` (403 for paid lessons).
  Future<Map<String, dynamic>> getPreviewVideoToken(int lessonId) async {
    try {
      final response = await _dio.get('/video/preview/$lessonId');
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } on DioException catch (e) {
      final status = e.response?.statusCode;
      final detail = extractErrorMessage(e, fallback: 'Preview not available.');
      return {
        'error': detail,
        'status_code': status,
        if (status == 403) 'requires_purchase': true,
        if (status == 404) 'not_uploaded': true,
      };
    } catch (e) {
      debugPrint('[ApiService] getPreviewVideoToken error: $e');
    }
    return {'error': 'Preview not available.'};
  }

  // ─── 5. CHECKOUT & ORDERS — CASHFREE (payments.py) ────────────────────────

  /// `POST /api/payments/cashfree/create`
  /// Recalculates item prices and delivery fees server-side, creates an Order,
  /// and returns `payment_session_id` (or grants access immediately when `payment_required == false`).
  Future<Map<String, dynamic>> createPaymentOrder({
    required String customerName,
    required String customerEmail,
    required String customerPhone,
    required List<Map<String, dynamic>> items,
    Map<String, dynamic>? shippingAddress,
  }) async {
    final hasSession = await AuthTokenStore.hasActiveSession();
    if (!hasSession) {
      return {'error': 'Please sign in before placing the order.'};
    }

    try {
      final payload = <String, dynamic>{
        'customer_name': customerName,
        'customer_email': customerEmail,
        'customer_phone': customerPhone,
        'items': items,
        'shipping_address': ?shippingAddress,
      };

      final response = await _dio.post('/payments/cashfree/create', data: payload);
      if ((response.statusCode == 200 || response.statusCode == 201) &&
          response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
      return {'error': 'Could not create payment order.'};
    } on DioException catch (e) {
      return {
        'error': extractErrorMessage(e, fallback: 'Payment creation failed.'),
      };
    } catch (e) {
      return {'error': 'Payment error: $e'};
    }
  }

  /// `GET /api/payments/cashfree/verify/<order_id>`
  /// Verifies payment status with Cashfree and grants `CourseEntitlement` records if paid.
  Future<Map<String, dynamic>> getPaymentStatus(String orderId) async {
    try {
      final response = await _dio.get('/payments/cashfree/verify/$orderId');
      if (response.statusCode == 200 && response.data is Map) {
        return Map<String, dynamic>.from(response.data as Map);
      }
    } catch (e) {
      debugPrint('[ApiService] getPaymentStatus error: $e');
    }
    return {'payment_status': 'PAYMENT_PENDING', 'is_paid': false};
  }

  /// `GET /api/payments/cashfree/orders`
  /// Returns the logged-in user's order history.
  Future<List<Map<String, dynamic>>> getMyOrders() async {
    try {
      final response = await _dio.get('/payments/cashfree/orders');
      if (response.statusCode == 200) {
        if (response.data is List) {
          return (response.data as List)
              .whereType<Map>()
              .map((e) => Map<String, dynamic>.from(e))
              .toList();
        }
        if (response.data is Map) {
          final map = Map<String, dynamic>.from(response.data as Map);
          if (map['orders'] is List) {
            return (map['orders'] as List)
                .whereType<Map>()
                .map((e) => Map<String, dynamic>.from(e))
                .toList();
          }
          return [map];
        }
      }
    } catch (e) {
      debugPrint('[ApiService] getMyOrders error: $e');
    }
    return [];
  }

  /// Finds a single order from the authenticated user's order history.
  Future<Map<String, dynamic>?> getMyOrderDetail(String orderId) async {
    final orders = await getMyOrders();
    for (final order in orders) {
      final id = (order['order_id'] ?? order['id'] ?? '').toString();
      if (id == orderId) return order;
    }
    return null;
  }

  // ─── OPTIONAL / LEGACY HELPERS (NON-BLOCKING) ─────────────────────────────

  Future<Map<String, AppFeatureModel>> getAppFeatures() async => {};

  Future<List<ReviewModel>> getCourseReviews(int courseId) async => [];

  Future<List<DiyKitVideoModel>> getDiyKitVideos() async => [];

  Future<DiyKitVideoModel?> getDiyKitVideo(int id) async => null;

  Future<List<Map<String, dynamic>>> getUserAddresses() async => [];

  Future<Map<String, dynamic>?> saveUserAddress(Map<String, dynamic> address) async => null;

  Future<Map<String, dynamic>> getAdminOrders({
    String? orderStatus,
    String? paymentStatus,
    String? search,
    int limit = 50,
    int offset = 0,
  }) async {
    return {'total': 0, 'orders': []};
  }

  Future<Map<String, dynamic>?> getAdminOrderDetail(String orderId) async => null;

  Future<Map<String, dynamic>> updateAdminOrderStatus(
    String orderId,
    String newStatus, {
    String? trackingNumber,
  }) async {
    return {'success': false, 'error': 'Use Admin Web portal to manage orders.'};
  }
}
