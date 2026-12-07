import 'package:dio/dio.dart';
import 'package:firebase_auth/firebase_auth.dart';

class ApiClient {
  final Dio _dio = Dio();

  Future<Response> get(String url) async {
    final token =
    await FirebaseAuth.instance.currentUser!
        .getIdToken();

    return _dio.get(
      url,
      options: Options(
        headers: {
          "Authorization": "Bearer $token",
        },
      ),
    );
  }
}