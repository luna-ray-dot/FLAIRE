class FFmpegKitSession {
  Future<int> getReturnCode() async => 0;
  Future<String> getAllLogsAsString() async => '';
}

class FFmpegKit {
  static Future<FFmpegKitSession> execute(String command) async {
    // No-op stub: return success
    return FFmpegKitSession();
  }
}

class ReturnCode {
  static bool isSuccess(int? code) => true;
}
