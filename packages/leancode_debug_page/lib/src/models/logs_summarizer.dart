abstract class const LogsSummarizer<T>() {
  static final recordsDivider = '_' * 50;

  Future<String> summarize(List<T> logs);
}
