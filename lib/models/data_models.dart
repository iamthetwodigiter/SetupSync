class SmsItem {
  final String address;
  final String body;
  final int date;
  final int type;
  bool selected;

  SmsItem({
    required this.address,
    required this.body,
    required this.date,
    required this.type,
    this.selected = true,
  });

  factory SmsItem.fromJson(Map<String, dynamic> json) {
    return SmsItem(
      address: json['address'] ?? '',
      body: json['body'] ?? '',
      date: json['date'] ?? 0,
      type: json['type'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'address': address,
    'body': body,
    'date': date,
    'type': type,
  };
}

class CallLogItem {
  final String number;
  final String name;
  final int date;
  final int duration;
  final int type;
  bool selected;

  CallLogItem({
    required this.number,
    required this.name,
    required this.date,
    required this.duration,
    required this.type,
    this.selected = true,
  });

  factory CallLogItem.fromJson(Map<String, dynamic> json) {
    return CallLogItem(
      number: json['number'] ?? '',
      name: json['name'] ?? '',
      date: json['date'] ?? 0,
      duration: json['duration'] ?? 0,
      type: json['type'] ?? 1,
    );
  }

  Map<String, dynamic> toJson() => {
    'number': number,
    'name': name,
    'date': date,
    'duration': duration,
    'type': type,
  };
}

class ContactItem {
  final String name;
  final String number;
  bool selected;

  ContactItem({
    required this.name,
    required this.number,
    this.selected = true,
  });

  factory ContactItem.fromJson(Map<String, dynamic> json) {
    return ContactItem(
      name: json['name'] ?? '',
      number: json['number'] ?? '',
    );
  }

  Map<String, dynamic> toJson() => {
    'name': name,
    'number': number,
  };
}
