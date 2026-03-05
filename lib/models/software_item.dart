class SoftwareItem {
  final String name;
  final String type;
  final String description;
  final String? url;
  final String? package;

  SoftwareItem({
    required this.name,
    required this.type,
    required this.description,
    this.url,
    this.package,
  });

  factory SoftwareItem.fromJson(Map<String, dynamic> json) {
    return SoftwareItem(
      name: json['name'],
      type: json['type'],
      description: json['description'],
      url: json['url'],
      package: json['package'],
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'type': type,
    'description': description,
    'url': url,
    'package': package,
  };

  static List<SoftwareItem> get catalog => [
    SoftwareItem(
      name: "Revanced YouTube",
      type: "github",
      url: "https://github.com/j-hc/revanced-magisk-module",
      description: "YouTube client with premium features and ad-blocking.",
    ),
    SoftwareItem(
      name: "MicroG",
      type: "github",
      url: "https://github.com/ReVanced/GmsCore",
      description: "Open source implementation of Google Play Services.",
    ),
    // SoftwareItem(
    //   name: "Seal",
    //   type: "github",
    //   url: "https://github.com/JunkFood02/Seal",
    //   description: "Video/Audio downloader based on yt-dlp.",
    // ),
    SoftwareItem(
      name: "WhatsApp",
      type: "playstore",
      package: "com.whatsapp",
      description: "Primary messaging and calling application.",
    ),
    SoftwareItem(
      name: "Spotify",
      type: "playstore",
      package: "com.spotify.music",
      description: "Music and podcast streaming service.",
    ),
    SoftwareItem(
      name: "ZArchiver",
      type: "playstore",
      package: "ru.zdevs.zarchiver",
      description: "Archive management and compression tool.",
    ),
    SoftwareItem(
      name: "ShinobiHaven",
      type: "github",
      url: "https://github.com/iamthetwodigiter/ShinobiHaven/",
      description: "Feature rich anime streaming app",
    ),
    SoftwareItem(
      name: "FileFlow",
      type: "github",
      url: "https://github.com/iamthetwodigiter/FileFlow/",
      description: "P2P file sharing app.",
    ),
    SoftwareItem(
      name: "FocusGuard",
      type: "github",
      url: "https://github.com/iamthetwodigiter/FocusGuard/",
      description: "Productivity and distraction blocker.",
    ),
    SoftwareItem(
      name: "Telegram",
      type: "playstore",
      package: "org.telegram.messenger",
      description: "Encrypted instant messaging and file sharing.",
    ),
    SoftwareItem(
      name: "Instagram",
      type: "playstore",
      package: "com.instagram.android",
      description: "Popular photo and video sharing social network.",
    ),
    SoftwareItem(
      name: "Discord",
      type: "playstore",
      package: "com.discord",
      description: "Voice, video, and text communication platform.",
    ),
    SoftwareItem(
      name: "VLC",
      type: "playstore",
      package: "org.videolan.vlc",
      description: "Open-source cross-platform multimedia player.",
    ),
    SoftwareItem(
      name: "Firefox",
      type: "playstore",
      package: "org.mozilla.firefox",
      description: "Privacy-focused web browser from Mozilla.",
    ),
    SoftwareItem(
      name: "Bitwarden",
      type: "playstore",
      package: "com.x8bit.bitwarden",
      description: "Secure open-source password manager.",
    ),
    SoftwareItem(
      name: "Obsidian",
      type: "playstore",
      package: "md.obsidian",
      description: "Powerful note-taking and knowledge graph tool.",
    ),
    SoftwareItem(
      name: "Brave",
      type: "playstore",
      package: "com.brave.browser",
      description: "Privacy browser with built-in ad blocking.",
    ),
    SoftwareItem(
      name: "LinkedIn",
      type: "playstore",
      package: "com.linkedin.android",
      description: "Professional networking and career development.",
    ),
    SoftwareItem(
      name: "Reddit",
      type: "playstore",
      package: "com.reddit.frontpage",
      description: "Social news aggregation and discussion platform.",
    ),
    SoftwareItem(
      name: "Slack",
      type: "playstore",
      package: "com.Slack",
      description: "Messaging and collaboration for teams.",
    ),
    SoftwareItem(
      name: "Pinterest",
      type: "playstore",
      package: "com.pinterest",
      description: "Visual discovery and inspiration platform.",
    ),
  ];
}
