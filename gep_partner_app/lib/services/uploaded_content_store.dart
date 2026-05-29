class UploadedContentStore {
  static Map<String, List<String>> content = {
    "learning": [],
    "marketing": [],
    "offers": [],
  };

  static void addContent(String category, String url) {
    content[category]?.add(url);
  }

  static List<String> getContent(String category) {
    return content[category] ?? [];
  }
}
